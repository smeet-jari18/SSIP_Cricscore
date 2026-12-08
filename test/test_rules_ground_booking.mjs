// Emulator Rules Tests for Ground Booking & Management (Phase 3)
// Port: Firestore emulator on 127.0.0.1:8085

const projectId = 'crickscore-dev';
const host = '127.0.0.1:8085';
const baseUrl = `http://${host}/v1/projects/${projectId}/databases/(default)/documents`;

function makeToken(uid) {
  const header = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
  const payload = Buffer.from(JSON.stringify({ sub: uid, user_id: uid, aud: projectId })).toString('base64url');
  return `${header}.${payload}.`;
}

async function run() {
  console.log('--- RUNNING EMULATOR RULES TESTS: GROUND BOOKING (PHASE 3) ---\n');

  const adminUid = 'admin_user_' + Date.now();
  const ownerUid = 'owner_user_' + Date.now();
  const player1Uid = 'player1_user_' + Date.now();
  const player2Uid = 'player2_user_' + Date.now();

  const adminToken = makeToken(adminUid);
  const ownerToken = makeToken(ownerUid);
  const player1Token = makeToken(player1Uid);
  const player2Token = makeToken(player2Uid);

  const groundId = 'ground_' + Date.now();
  const slotDate = '20261225';
  const slotTime = '0800';
  const slotKey = `${slotDate}_${slotTime}`;
  const bookingId = `${groundId}_${slotKey}`;

  let passed = 0;
  let failed = 0;

  async function assertRule(name, expectedAllowed, fn) {
    try {
      const res = await fn();
      const isAllowed = res.status < 400;
      if (isAllowed === expectedAllowed) {
        console.log(`[PASS] ${name} (status: ${res.status}, allowed: ${isAllowed})`);
        passed++;
      } else {
        console.error(`[FAIL] ${name} (expected allowed=${expectedAllowed}, got status ${res.status})`);
        failed++;
      }
    } catch (e) {
      console.error(`[ERROR] ${name}: ${e.message}`);
      failed++;
    }
  }

  // Setup: Register admin in admins/{adminUid} using emulator admin token
  await fetch(`${baseUrl}/admins/${adminUid}`, {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
      Authorization: 'Bearer owner',
    },
    body: JSON.stringify({
      fields: { is_superadmin: { booleanValue: true } },
    }),
  });

  // 1. Owner can submit application
  await assertRule('1. Owner can submit ground application', true, () =>
    fetch(`${baseUrl}/ground_applications/${ownerUid}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${ownerToken}`,
      },
      body: JSON.stringify({
        fields: {
          owner_name: { stringValue: 'Owner Test' },
          ground_name: { stringValue: 'Test Arena' },
          city: { stringValue: 'Surat' },
          status: { stringValue: 'pending' },
          terms_accepted: { booleanValue: true },
        },
      }),
    })
  );

  // 2. Stranger cannot approve application
  await assertRule('2. Stranger cannot approve ground application', false, () =>
    fetch(`${baseUrl}/ground_applications/${ownerUid}?updateMask.fieldPaths=status`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${player1Token}`,
      },
      body: JSON.stringify({
        fields: { status: { stringValue: 'approved' } },
      }),
    })
  );

  // 3. Admin can approve application
  await assertRule('3. Admin can approve ground application', true, () =>
    fetch(`${baseUrl}/ground_applications/${ownerUid}?updateMask.fieldPaths=status`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminToken}`,
      },
      body: JSON.stringify({
        fields: { status: { stringValue: 'approved' } },
      }),
    })
  );

  // 4. Admin creates the ground with verification_level = 'new'
  await assertRule('4. Admin creates ground doc', true, () =>
    fetch(`${baseUrl}/grounds/${groundId}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminToken}`,
      },
      body: JSON.stringify({
        fields: {
          owner_uid: { stringValue: ownerUid },
          name: { stringValue: 'Test Arena' },
          city: { stringValue: 'Surat' },
          price_per_hour: { integerValue: 600 },
          is_active: { booleanValue: true },
          verified: { booleanValue: true },
          verification_level: { stringValue: 'new' },
          total_completed_bookings: { integerValue: 0 },
          report_count: { integerValue: 0 },
        },
      }),
    })
  );

  // 5. Owner cannot unilaterally change verification_level to 'verified'
  await assertRule('5. Owner cannot tamper with verification_level', false, () =>
    fetch(`${baseUrl}/grounds/${groundId}?updateMask.fieldPaths=verification_level`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${ownerToken}`,
      },
      body: JSON.stringify({
        fields: { verification_level: { stringValue: 'verified' } },
      }),
    })
  );

  // 6. User creates atomic booking & booked_slots lock
  await assertRule('6. User can create booking with paired slot lock', true, () =>
    fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${player1Token}`,
      },
      body: JSON.stringify({
        writes: [
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/bookings/${bookingId}`,
              fields: {
                ground_id: { stringValue: groundId },
                user_id: { stringValue: player1Uid },
                owner_uid: { stringValue: ownerUid },
                date: { stringValue: '2026-12-25' },
                start_time: { stringValue: '08:00' },
                end_time: { stringValue: '09:00' },
                amount: { integerValue: 600 },
                status: { stringValue: 'pending' },
              },
            },
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/grounds/${groundId}/booked_slots/${slotKey}`,
              fields: {
                status: { stringValue: 'booked' },
                user_id: { stringValue: player1Uid },
              },
            },
          },
        ],
      }),
    })
  );

  // 7. Another user CANNOT create booking for the same slot (already locked)
  await assertRule('7. Double booking prevention for already locked slot', false, () =>
    fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${player2Token}`,
      },
      body: JSON.stringify({
        writes: [
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/bookings/${bookingId}`,
              fields: {
                ground_id: { stringValue: groundId },
                user_id: { stringValue: player2Uid },
                owner_uid: { stringValue: ownerUid },
                date: { stringValue: '2026-12-25' },
                start_time: { stringValue: '08:00' },
                end_time: { stringValue: '09:00' },
                amount: { integerValue: 600 },
                status: { stringValue: 'pending' },
              },
            },
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/grounds/${groundId}/booked_slots/${slotKey}`,
              fields: {
                status: { stringValue: 'booked' },
                user_id: { stringValue: player2Uid },
              },
            },
          },
        ],
      }),
    })
  );

  // 8. Two different grounds can book the exact same slot at the same time without collision
  const ground2Id = 'ground_two_' + Date.now();
  const booking2Id = `${ground2Id}_${slotKey}`;
  await assertRule('8a. Create second ground doc', true, () =>
    fetch(`${baseUrl}/grounds/${ground2Id}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminToken}`,
      },
      body: JSON.stringify({
        fields: {
          owner_uid: { stringValue: ownerUid },
          name: { stringValue: 'Second Arena' },
          city: { stringValue: 'Surat' },
          price_per_hour: { integerValue: 800 },
          is_active: { booleanValue: true },
          verified: { booleanValue: true },
          verification_level: { stringValue: 'new' },
          total_completed_bookings: { integerValue: 0 },
          report_count: { integerValue: 0 },
        },
      }),
    })
  );

  await assertRule('8b. Second ground books the same slot at the same time without collision', true, () =>
    fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${player2Token}`,
      },
      body: JSON.stringify({
        writes: [
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/bookings/${booking2Id}`,
              fields: {
                ground_id: { stringValue: ground2Id },
                user_id: { stringValue: player2Uid },
                owner_uid: { stringValue: ownerUid },
                date: { stringValue: '2026-12-25' },
                start_time: { stringValue: '08:00' },
                end_time: { stringValue: '09:00' },
                amount: { integerValue: 800 },
                status: { stringValue: 'pending' },
              },
            },
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/grounds/${ground2Id}/booked_slots/${slotKey}`,
              fields: {
                status: { stringValue: 'booked' },
                user_id: { stringValue: player2Uid },
              },
            },
          },
        ],
      }),
    })
  );

  // 9. Admin audit trail is immutable (cannot be deleted)
  const auditId = 'audit_' + Date.now();
  await assertRule('9. Admin can create audit entry', true, () =>
    fetch(`${baseUrl}/admin_audit/${auditId}`, {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${adminToken}`,
      },
      body: JSON.stringify({
        fields: {
          action: { stringValue: 'verify_ground' },
          target_id: { stringValue: groundId },
        },
      }),
    })
  );

  await assertRule('10. Admin audit cannot be deleted', false, () =>
    fetch(`${baseUrl}/admin_audit/${auditId}`, {
      method: 'DELETE',
      headers: {
        Authorization: `Bearer ${adminToken}`,
      },
    })
  );

  console.log(`\n--- RULES TEST RESULTS: ${passed} passed, ${failed} failed ---`);
  if (failed > 0) process.exit(1);
}

run().catch((err) => {
  console.error(err);
  process.exit(1);
});

