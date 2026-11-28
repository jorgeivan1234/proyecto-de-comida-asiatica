import { importPKCS8, SignJWT } from "npm:jose@5.9.6";
import { verifyFirebaseIdToken } from "../_shared/firebase_auth.ts";

const firebaseProjectId = "comida-asiatica-2026";
const oauthTokenUrl = "https://oauth2.googleapis.com/token";
const identityToolkitScope =
  "https://www.googleapis.com/auth/identitytoolkit";
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function requiredEnv(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`Missing environment variable: ${name}`);
  return value;
}

type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri: string;
};

async function getGoogleAccessToken(
  serviceAccount: ServiceAccount,
): Promise<string> {
  const privateKey = await importPKCS8(
    serviceAccount.private_key,
    "RS256",
  );
  const assertion = await new SignJWT({
    scope: identityToolkitScope,
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(serviceAccount.client_email)
    .setAudience(oauthTokenUrl)
    .setIssuedAt()
    .setExpirationTime("1h")
    .sign(privateKey);

  const response = await fetch(oauthTokenUrl, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!response.ok) {
    console.error("Google OAuth token request failed:", response.status);
    throw new Error("Could not authorize the Firebase user update.");
  }

  const tokenResult = await response.json();
  if (typeof tokenResult.access_token !== "string") {
    throw new Error("Google OAuth did not return an access token.");
  }
  return tokenResult.access_token;
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  const firebaseUser = await verifyFirebaseIdToken(request);
  if (!firebaseUser) {
    return jsonResponse({ error: "La sesión de Firebase no es válida." }, 401);
  }

  try {
    const serviceAccount = JSON.parse(
      requiredEnv("FIREBASE_SERVICE_ACCOUNT_JSON"),
    ) as ServiceAccount;
    if (
      serviceAccount.project_id !== firebaseProjectId ||
      typeof serviceAccount.client_email !== "string" ||
      typeof serviceAccount.private_key !== "string"
    ) {
      throw new Error("Firebase service account configuration is invalid.");
    }

    const googleAccessToken = await getGoogleAccessToken(serviceAccount);
    const response = await fetch(
      `https://identitytoolkit.googleapis.com/v1/projects/${firebaseProjectId}/accounts:update`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${googleAccessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          localId: firebaseUser.uid,
          customAttributes: JSON.stringify({ role: "authenticated" }),
        }),
      },
    );
    if (!response.ok) {
      console.error("Firebase custom claim update failed:", response.status);
      return jsonResponse(
        { error: "No se pudo habilitar el acceso a la base de datos." },
        502,
      );
    }

    return jsonResponse({ role: "authenticated" });
  } catch (error) {
    console.error("Could not prepare Firebase database access:", error);
    return jsonResponse(
      { error: "No se pudo preparar el acceso a la base de datos." },
      500,
    );
  }
});
