// Uploads build/seed/properties.json to the Firestore "properties" collection.
//
// The app cannot write listings itself (firestore.rules blocks it), so the
// listings are added by the project owner with this script. It uses the
// account you signed in with in the Firebase CLI (`firebase login`).
//
// Run from the project folder:
//   dart run tool/export_properties.dart
//   node tool/seed_firestore.js
//
// Running it again updates the same 12 documents (p1 ... p12); it does not
// create duplicates.
const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const PROJECT_ID = 'propmap-real-estate';
const INPUT = path.join(__dirname, '..', 'build', 'seed', 'properties.json');

// Reuse the Firebase CLI's sign-in to get a Google access token.
const toolsDir = path.join(
  execSync('npm root -g').toString().trim(),
  'firebase-tools',
  'lib',
);
const auth = require(path.join(toolsDir, 'auth.js'));
const scopes = require(path.join(toolsDir, 'scopes.js'));

// Converts a plain JSON value into Firestore's REST format.
function toValue(value, key) {
  if (key === 'listedAt') return { timestampValue: value };
  if (Array.isArray(value)) {
    return { arrayValue: { values: value.map((v) => toValue(v)) } };
  }
  if (typeof value === 'number') {
    return Number.isInteger(value)
      ? { integerValue: String(value) }
      : { doubleValue: value };
  }
  if (typeof value === 'boolean') return { booleanValue: value };
  if (value === null) return { nullValue: null };
  return { stringValue: String(value) };
}

async function main() {
  const listings = JSON.parse(fs.readFileSync(INPUT, 'utf8'));
  const account = auth.getGlobalDefaultAccount();
  if (!account) throw new Error('Not signed in. Run: firebase login');
  const { access_token: token } = await auth.getAccessToken(
    account.tokens.refresh_token,
    [scopes.CLOUD_PLATFORM],
  );

  const base = `projects/${PROJECT_ID}/databases/(default)/documents`;
  const writes = listings.map(({ id, ...data }) => ({
    update: {
      name: `${base}/properties/${id}`,
      fields: Object.fromEntries(
        Object.entries(data).map(([k, v]) => [k, toValue(v, k)]),
      ),
    },
  }));

  const response = await fetch(
    `https://firestore.googleapis.com/v1/${base}:commit`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ writes }),
    },
  );
  const result = await response.json();
  if (!response.ok) {
    throw new Error(JSON.stringify(result.error || result));
  }
  console.log(`Uploaded ${writes.length} listings to ${PROJECT_ID}/properties`);
}

main().catch((error) => {
  console.error('Seeding failed:', error.message);
  process.exit(1);
});
