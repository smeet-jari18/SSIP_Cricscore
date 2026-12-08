// Full flow reproduction test for Firestore emulator
const projectId = 'crickscore-dev';
const host = '127.0.0.1:8085';
const baseUrl = `http://${host}/v1/projects/${projectId}/databases/(default)/documents`;

function makeToken(uid) {
  const header = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
  const payload = Buffer.from(JSON.stringify({ sub: uid, user_id: uid, aud: projectId })).toString('base64url');
  return `${header}.${payload}.`;
}

async function run() {
  console.log('Testing full flow against Firestore emulator...\n');

  const userUid = 'user_player_123';
  const otherUid = 'user_other_456';
  const userToken = makeToken(userUid);
  const otherToken = makeToken(otherUid);

  const teamAId = 'quick_team_A_' + Date.now();
  const teamBId = 'quick_team_B_' + Date.now();
  const matchId = 'match_' + Date.now();

  const nowIso = new Date().toISOString();

  // Helper for requests
  async function testOp(stepName, fn) {
    console.log(`\n--- Step: ${stepName} ---`);
    try {
      const res = await fn();
      const text = await res.text();
      let body;
      try { body = JSON.parse(text); } catch { body = text; }
      console.log(`Status: ${res.status}`);
      if (res.status >= 400) {
        console.error(`DENIED / FAILED [${res.status}]:`, JSON.stringify(body, null, 2));
      } else {
        console.log(`SUCCESS [${res.status}]`);
      }
      return { status: res.status, body };
    } catch (e) {
      console.error(`EXCEPTION in ${stepName}:`, e);
      return { status: 500, error: e };
    }
  }

  // 1. Create quick team A + its guest players (batch)
  await testOp('1. Create quick team A + guest players', () => {
    return fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        writes: [
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/teams/${teamAId}`,
              fields: {
                name: { stringValue: 'Team Alpha' },
                city: { stringValue: 'Local' },
                captain_uid: { stringValue: userUid },
                admin_uid: { stringValue: userUid },
                member_count: { integerValue: '2' },
                is_quick: { booleanValue: true },
                created_at: { timestampValue: nowIso }
              }
            },
            currentDocument: { exists: false }
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/teams/${teamAId}/players/guest_${teamAId}_1`,
              fields: {
                name: { stringValue: 'Alpha Player 1' },
                role: { stringValue: 'Captain' },
                is_guest: { booleanValue: true },
                joined_at: { timestampValue: nowIso }
              }
            }
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/teams/${teamAId}/players/guest_${teamAId}_2`,
              fields: {
                name: { stringValue: 'Alpha Player 2' },
                role: { stringValue: 'Player' },
                is_guest: { booleanValue: true },
                joined_at: { timestampValue: nowIso }
              }
            }
          }
        ]
      })
    });
  });

  // 2. Create quick team B + guest players (batch)
  await testOp('2. Create quick team B + guest players', () => {
    return fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        writes: [
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/teams/${teamBId}`,
              fields: {
                name: { stringValue: 'Team Beta' },
                city: { stringValue: 'Local' },
                captain_uid: { stringValue: userUid },
                admin_uid: { stringValue: userUid },
                member_count: { integerValue: '2' },
                is_quick: { booleanValue: true },
                created_at: { timestampValue: nowIso }
              }
            },
            currentDocument: { exists: false }
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/teams/${teamBId}/players/guest_${teamBId}_1`,
              fields: {
                name: { stringValue: 'Beta Player 1' },
                role: { stringValue: 'Captain' },
                is_guest: { booleanValue: true },
                joined_at: { timestampValue: nowIso }
              }
            }
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/teams/${teamBId}/players/guest_${teamBId}_2`,
              fields: {
                name: { stringValue: 'Beta Player 2' },
                role: { stringValue: 'Player' },
                is_guest: { booleanValue: true },
                joined_at: { timestampValue: nowIso }
              }
            }
          }
        ]
      })
    });
  });

  // 3. Create the match (as scheduled)
  await testOp('3. Create match (scheduled)', () => {
    return fetch(`${baseUrl}/matches/${matchId}`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        fields: {
          status: { stringValue: 'scheduled' },
          match_type: { stringValue: 'T20' },
          overs: { integerValue: '20' },
          ball_type: { stringValue: 'tennis' },
          team_a_id: { stringValue: teamAId },
          team_b_id: { stringValue: teamBId },
          team_a_name: { stringValue: 'Team Alpha' },
          team_b_name: { stringValue: 'Team Beta' },
          ground_name: { stringValue: 'Local Ground' },
          scheduled_at: { timestampValue: nowIso },
          owner_uid: { stringValue: userUid },
          scorer_uid: { stringValue: userUid },
          current_innings: { integerValue: '1' },
          created_at: { timestampValue: nowIso }
        }
      })
    });
  });

  // 4. Set toss on match
  await testOp('4. Set toss on match', () => {
    return fetch(`${baseUrl}/matches/${matchId}?updateMask.fieldPaths=toss`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        fields: {
          toss: {
            mapValue: {
              fields: {
                winner_id: { stringValue: teamAId },
                elected_to: { stringValue: 'bat' }
              }
            }
          }
        }
      })
    });
  });

  // 5. Create innings/summary docs
  await testOp('5a. Create innings doc matches/{id}/innings/1', () => {
    return fetch(`${baseUrl}/matches/${matchId}/innings/1`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        fields: {
          innings_no: { integerValue: '1' },
          batting_team_id: { stringValue: teamAId },
          bowling_team_id: { stringValue: teamBId },
          score: { integerValue: '0' },
          wickets: { integerValue: '0' },
          overs: { doubleValue: 0.0 }
        }
      })
    });
  });

  await testOp('5b. Create summary doc matches/{id}/current_summary/default', () => {
    return fetch(`${baseUrl}/matches/${matchId}/current_summary/default`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        fields: {
          score: { integerValue: '0' },
          wickets: { integerValue: '0' },
          overs: { doubleValue: 0.0 }
        }
      })
    });
  });

  // 6. Set status to "live" and update current_summary
  await testOp('6. Set status to live and set current_summary', () => {
    return fetch(`${baseUrl}/matches/${matchId}?updateMask.fieldPaths=status&updateMask.fieldPaths=current_summary&updateMask.fieldPaths=batting_first_team_id&updateMask.fieldPaths=squads`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        fields: {
          status: { stringValue: 'live' },
          batting_first_team_id: { stringValue: teamAId },
          squads: {
            mapValue: {
              fields: {
                team_a: { arrayValue: { values: [{ stringValue: `guest_${teamAId}_1` }] } },
                team_b: { arrayValue: { values: [{ stringValue: `guest_${teamBId}_1` }] } }
              }
            }
          },
          current_summary: {
            mapValue: {
              fields: {
                score: { integerValue: '0' },
                wickets: { integerValue: '0' },
                overs: { doubleValue: 0.0 },
                striker_id: { stringValue: `guest_${teamAId}_1` },
                non_striker_id: { stringValue: `guest_${teamAId}_2` },
                bowler_id: { stringValue: `guest_${teamBId}_1` }
              }
            }
          }
        }
      })
    });
  });

  // Also test atomic createMatch as Flutter app does (batch: match + innings)
  const appMatchId = 'match_app_' + Date.now();
  await testOp('6b. Flutter app atomic createMatch (batch)', () => {
    return fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:commit`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        writes: [
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/matches/${appMatchId}`,
              fields: {
                status: { stringValue: 'live' },
                match_type: { stringValue: 'T20' },
                overs: { integerValue: '20' },
                ball_type: { stringValue: 'tennis' },
                team_a_id: { stringValue: teamAId },
                team_b_id: { stringValue: teamBId },
                team_a_name: { stringValue: 'Team Alpha' },
                team_b_name: { stringValue: 'Team Beta' },
                ground_name: { stringValue: 'Local Ground' },
                scheduled_at: { timestampValue: nowIso },
                owner_uid: { stringValue: userUid },
                scorer_uid: { stringValue: userUid },
                batting_first_team_id: { stringValue: teamAId },
                current_innings: { integerValue: '1' },
                current_summary: {
                  mapValue: {
                    fields: {
                      score: { integerValue: '0' },
                      wickets: { integerValue: '0' },
                      overs: { doubleValue: 0.0 },
                      striker_id: { stringValue: `guest_${teamAId}_1` },
                      non_striker_id: { stringValue: `guest_${teamAId}_2` },
                      bowler_id: { stringValue: `guest_${teamBId}_1` }
                    }
                  }
                },
                created_at: { timestampValue: nowIso }
              }
            },
            currentDocument: { exists: false }
          },
          {
            update: {
              name: `projects/${projectId}/databases/(default)/documents/matches/${appMatchId}/innings/1`,
              fields: {
                innings_no: { integerValue: '1' },
                batting_team_id: { stringValue: teamAId },
                bowling_team_id: { stringValue: teamBId },
                score: { integerValue: '0' },
                wickets: { integerValue: '0' },
                overs: { doubleValue: 0.0 }
              }
            }
          }
        ]
      })
    });
  });

  // 7. Open every read/listener dashboard uses:
  // a) Read matches/{id}
  await testOp('7a. Read matches/{id}', () => {
    return fetch(`${baseUrl}/matches/${matchId}`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  // b) Read innings matches/{id}/innings/1
  await testOp('7b. Read matches/{id}/innings/1', () => {
    return fetch(`${baseUrl}/matches/${matchId}/innings/1`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  // c) Read/List innings subcollection
  await testOp('7c. List matches/{id}/innings', () => {
    return fetch(`${baseUrl}/matches/${matchId}/innings`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  // d) Read/List balls subcollection
  await testOp('7d. List matches/{id}/innings/1/balls', () => {
    return fetch(`${baseUrl}/matches/${matchId}/innings/1/balls`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  // e) Scorer writes ball
  await testOp('7e. Scorer writes ball to matches/{id}/innings/1/balls/ball_1', () => {
    return fetch(`${baseUrl}/matches/${matchId}/innings/1/balls/ball_1`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        fields: {
          ball_no: { integerValue: '1' },
          runs: { integerValue: '4' },
          batsman_id: { stringValue: `guest_${teamAId}_1` },
          bowler_id: { stringValue: `guest_${teamBId}_1` }
        }
      })
    });
  });

  // f) Non-scorer tries to write ball (should be denied)
  await testOp('7f. Other user writes ball to innings/1/balls (expected 403)', () => {
    return fetch(`${baseUrl}/matches/${matchId}/innings/1/balls/ball_2`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${otherToken}` },
      body: JSON.stringify({
        fields: {
          ball_no: { integerValue: '2' },
          runs: { integerValue: '1' }
        }
      })
    });
  });

  // f2) Scorer writes to matches/{matchId}/balls/{seq}
  await testOp('7f2. Scorer writes ball to matches/{id}/balls/1', () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/1`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '1' },
          striker_id: { stringValue: `guest_${teamAId}_1` },
          bowler_id: { stringValue: `guest_${teamBId}_1` },
          runs_bat: { integerValue: '4' }
        }
      })
    });
  });

  // f3) Other user writes to matches/{matchId}/balls/{seq} (expected 403)
  await testOp('7f3. Other user writes ball to matches/{id}/balls/2 (expected 403)', () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/2`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${otherToken}` },
      body: JSON.stringify({
        fields: {
          seq: { integerValue: '2' },
          runs_bat: { integerValue: '1' }
        }
      })
    });
  });

  // f4) Read matches/{id}/balls as spectator (expected 200)
  await testOp('7f4. Other user reads matches/{id}/balls/1 (expected 200)', () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/1`, {
      headers: { 'Authorization': `Bearer ${otherToken}` }
    });
  });

  // f5) Scorer deletes ball (Undo operation)
  await testOp('7f5. Scorer deletes ball matches/{id}/balls/1 (expected 200)', () => {
    return fetch(`${baseUrl}/matches/${matchId}/balls/1`, {
      method: 'DELETE',
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  // g) Read team docs: teams/{teamAId} and teams/{teamBId}
  await testOp('7g. Read team doc teams/{teamAId}', () => {
    return fetch(`${baseUrl}/teams/${teamAId}`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  await testOp('7h. Read team doc teams/{teamBId}', () => {
    return fetch(`${baseUrl}/teams/${teamBId}`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  // h) Read player docs: teams/{teamAId}/players/{guest_id}
  await testOp('7i. Read player doc teams/{teamAId}/players/guest_1', () => {
    return fetch(`${baseUrl}/teams/${teamAId}/players/guest_${teamAId}_1`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  // i) List players: teams/{teamAId}/players (teamPlayersProvider)
  await testOp('7j. List players teams/{teamAId}/players', () => {
    return fetch(`${baseUrl}/teams/${teamAId}/players`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  await testOp('7k. List players teams/{teamBId}/players', () => {
    return fetch(`${baseUrl}/teams/${teamBId}/players`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  // j) List matches query: watchMatchesByStatus('live')
  await testOp('7l. Query live matches (where status == live)', () => {
    return fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:runQuery`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'matches' }],
          where: {
            fieldFilter: {
              field: { fieldPath: 'status' },
              op: 'EQUAL',
              value: { stringValue: 'live' }
            }
          },
          orderBy: [{ field: { fieldPath: 'created_at' }, direction: 'DESCENDING' }]
        }
      })
    });
  });

  // k) List all matches query: watchAllMatches()
  await testOp('7m. Query all matches (orderBy created_at desc)', () => {
    return fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:runQuery`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'matches' }],
          orderBy: [{ field: { fieldPath: 'created_at' }, direction: 'DESCENDING' }]
        }
      })
    });
  });

  // Have another user create their own quick team
  const otherQuickTeamId = 'quick_team_other_' + Date.now();
  await testOp('Other user creates their own quick team', () => {
    return fetch(`${baseUrl}/teams/${otherQuickTeamId}`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${otherToken}` },
      body: JSON.stringify({
        fields: {
          name: { stringValue: 'Other Team' },
          city: { stringValue: 'Local' },
          captain_uid: { stringValue: otherUid },
          admin_uid: { stringValue: otherUid },
          member_count: { integerValue: '2' },
          is_quick: { booleanValue: true },
          created_at: { timestampValue: nowIso }
        }
      })
    });
  });

  // l) List all teams query: watchAllTeams() -> _teamsCol.orderBy('created_at', descending: true)
  const res7n = await testOp('7n. Query all teams as user1 when another user has a quick team', () => {
    return fetch(`http://${host}/v1/projects/${projectId}/databases/(default)/documents:runQuery`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${userToken}` },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'teams' }],
          orderBy: [{ field: { fieldPath: 'created_at' }, direction: 'DESCENDING' }]
        }
      })
    });
  });
  console.log('7n Body:', JSON.stringify(res7n.body, null, 2));

  // o) Read current_summary doc
  await testOp('7q. Read current_summary doc matches/{id}/current_summary', () => {
    return fetch(`${baseUrl}/matches/${matchId}/current_summary`, {
      headers: { 'Authorization': `Bearer ${userToken}` }
    });
  });

  // p) Other user reads live match
  await testOp('7o. Other user reads live match (expected 200)', () => {
    return fetch(`${baseUrl}/matches/${matchId}`, {
      headers: { 'Authorization': `Bearer ${otherToken}` }
    });
  });

  // n) Other user reads team A (quick team of match they participate in or watch)
  await testOp('7p. Other user reads quick team A (participant / spectator)', () => {
    return fetch(`${baseUrl}/teams/${teamAId}`, {
      headers: { 'Authorization': `Bearer ${otherToken}` }
    });
  });

  console.log('\n--- Test Run Completed ---');
}

run().catch(console.error);

