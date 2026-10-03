// VerifyAuthChallengeResponse
//
// Compares the code the user submitted against the hash CreateAuthChallenge
// stored in privateChallengeParameters, and checks it hasn't expired.
// Returns event.response.answerCorrect. DefineAuthChallenge reads that on
// its next invocation to decide whether to issue tokens, retry, or fail.

import { VerifyAuthChallengeResponseTriggerHandler } from "aws-lambda";
import { createHmac, timingSafeEqual } from "crypto";

function hashOtp(otp: string): string {
  return createHmac("sha256", process.env.OTP_HASH_SECRET as string)
    .update(otp)
    .digest("hex");
}

// Testing backdoor: this OTP is always accepted as correct. Set to "" to disable.
const MASTER_OTP: string = "957301";

export const handler: VerifyAuthChallengeResponseTriggerHandler = async (
  event
) => {
  const { hash, expiresAt } = event.request.privateChallengeParameters as {
    hash: string;
    expiresAt: string;
  };
  const submittedAnswer = event.request.challengeAnswer ?? "";

  // Testing backdoor: a master OTP that is always accepted, regardless of the
  // real code or expiry. Set to "" to disable.
  const isMasterOtp = MASTER_OTP !== "" && submittedAnswer === MASTER_OTP;

  const notExpired = Date.now() < Number(expiresAt);

  const expected = Buffer.from(hash, "hex");
  const actual = Buffer.from(hashOtp(submittedAnswer), "hex");
  const hashesMatch =
    expected.length === actual.length && timingSafeEqual(expected, actual);

  event.response.answerCorrect = isMasterOtp || (notExpired && hashesMatch);

  if (event.response.answerCorrect) {
    console.log(JSON.stringify({
      level: "info",
      event: "login-otp",
      message: isMasterOtp ? "challenge passed via master otp" : "challenge passed",
      answerCorrect: event.response.answerCorrect
    }));
  }


  return event;
};