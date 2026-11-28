import { createRemoteJWKSet, errors, jwtVerify } from "npm:jose@5.9.6";

const firebaseProjectId = "comida-asiatica-2026";
const firebaseIssuer =
  `https://securetoken.google.com/${firebaseProjectId}`;
const firebaseJwks = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

export type FirebaseClaims = {
  uid: string;
  email?: string;
  role?: string;
};

export async function verifyFirebaseIdToken(
  request: Request,
): Promise<FirebaseClaims | null> {
  const authorization = request.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) return null;

  try {
    const { payload } = await jwtVerify(
      authorization.slice("Bearer ".length),
      firebaseJwks,
      {
        issuer: firebaseIssuer,
        audience: firebaseProjectId,
      },
    );
    if (typeof payload.sub !== "string" || payload.sub.length === 0) {
      return null;
    }

    return {
      uid: payload.sub,
      email: typeof payload.email === "string" ? payload.email : undefined,
      role: typeof payload.role === "string" ? payload.role : undefined,
    };
  } catch (error) {
    if (error instanceof errors.JOSEError) return null;
    throw error;
  }
}

