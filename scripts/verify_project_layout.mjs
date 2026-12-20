import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const read = (path) => readFileSync(join(root, path), 'utf8');
const json = (path) => JSON.parse(read(path));
const firebase = json('backend/firebase.json');
assert.equal(firebase.functions.source, 'functions');
for (const section of ['firestore', 'storage']) {
  assert.ok(existsSync(join(root, 'backend', firebase[section].rules)), `${section} rules are missing`);
}
assert.ok(existsSync(join(root, 'backend', firebase.firestore.indexes)));
assert.ok(existsSync(join(root, 'backend', firebase.functions.source, 'package.json')));
const aliases = json('backend/.firebaserc').projects;
for (const flavor of ['dev', 'prod']) {
  const android = json(`frontend/android/app/src/${flavor}/google-services.json`);
  assert.equal(android.project_info.project_id, aliases[flavor]);
  assert.ok(android.client.some((client) => client.client_info.android_client_info.package_name === 'com.snapandgo.shadowwrestling'));
  const plist = read(`frontend/firebase/environments/${flavor}/GoogleService-Info.plist`);
  assert.ok(plist.includes(`<string>${aliases[flavor]}</string>`));
}
const bootstrap = read('frontend/lib/core/firebase_bootstrap.dart');
for (const [service, port] of Object.entries({auth: 9099, firestore: 8080, functions: 5001, storage: 9199})) {
  assert.equal(firebase.emulators[service].port, port);
  assert.ok(bootstrap.includes(`= ${port};`), `Client port for ${service} does not match`);
}
for (const path of ['frontend/pubspec.yaml', 'frontend/lib/main.dart', 'frontend/ios/scripts/configure_firebase.sh', 'backend/functions/scripts/verify_app_check_config.js']) {
  assert.ok(existsSync(join(root, path)), `Missing ${path}`);
}
console.log('Verified deployment paths, native client project IDs, and emulator ports.');
