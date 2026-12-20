const {execFileSync} = require("node:child_process");
const path = require("node:path");
const test = require("node:test");

test("Android-only production deploy keeps protected billing without Apple secrets", () => {
  // A separate process exercises module discovery with only the CLI-provided project ID,
  // without changing the environment/cache of the legacy Apple test suite.
  const discoveryEnv = {...process.env, GCLOUD_PROJECT: "snap-and-go-prod"};
  for (const key of ["ENABLE_APPLE_IAP", "ENFORCE_APP_CHECK",
    "ENABLE_SCHEDULED_WORKOUT_PUSH", "FUNCTIONS_RUNTIME_SERVICE_ACCOUNT"]) {
    delete discoveryEnv[key];
  }
  execFileSync(process.execPath, ["-e", `
    const assert = require("node:assert/strict");
    const functions = require("./index");
    assert.equal(process.env.ENFORCE_APP_CHECK, "true");
    assert.equal(process.env.FUNCTIONS_RUNTIME_SERVICE_ACCOUNT,
      "snap-go-runtime@snap-and-go-prod.iam.gserviceaccount.com");
    assert.equal(functions.handleAppStoreSubscriptionNotification, undefined);
    assert.equal(typeof functions.handlePlaySubscriptionNotification, "function");
    assert.equal(typeof functions.sendScheduledWorkoutReminders, "function");
    for (const fn of Object.values(functions)) {
      const endpoint = fn.__endpoint;
      if (!endpoint) continue;
      assert.equal(endpoint.minInstances, 0);
      assert.equal(endpoint.maxInstances, 5);
      assert.equal(endpoint.serviceAccountEmail, process.env.FUNCTIONS_RUNTIME_SERVICE_ACCOUNT);
      assert.deepEqual(endpoint.secretEnvironmentVariables || [], []);
    }
    (async () => {
      await assert.rejects(functions.verifySubscriptionPurchase.run({
        auth: {uid: "android-config-test"},
        data: {
          productId: "snap_go_pro_monthly",
          source: "app_store",
          verificationData: "unused-receipt",
        },
      }), {code: "failed-precondition"});
    })().catch(error => { console.error(error); process.exitCode = 1; });
  `], {
    cwd: path.resolve(__dirname, ".."),
    env: discoveryEnv,
    stdio: "pipe",
  });
});
