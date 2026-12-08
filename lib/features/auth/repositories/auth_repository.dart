import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cricscore_flutter/core/config/app_config.dart';
import 'package:cricscore_flutter/core/utils/code_utils.dart';
import 'package:cricscore_flutter/core/utils/firestore_debug_wrapper.dart';
import 'package:cricscore_flutter/features/auth/models/user_profile.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cricscore_flutter/core/diagnostics/debug_error_collector.dart';

class AuthFailure implements Exception {
  final String message;
  final String? code;
  final String? rawType;
  final dynamic rawError;

  const AuthFailure(
    this.message, [
    this.code,
    this.rawType,
    this.rawError,
  ]);

  @override
  String toString() => message;
}

class AuthRepository {
  final FirebaseAuth? _authInstance;
  final FirebaseFirestore? _firestoreInstance;

  FirebaseAuth get _auth => _authInstance ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreInstance ?? FirebaseFirestore.instance;

  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _authInstance = auth,
        _firestoreInstance = firestore;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserProfile> signUpWithEmail({
    required String email,
    required String password,
    required String name,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Failed to create account.');
      }

      await user.updateDisplayName(name.trim());

      final profile = UserProfile(
        id: user.uid,
        name: name.trim(),
        email: cleanEmail,
        role: 'All-rounder',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(profile.toFirestore());

      // Send verification email right after account creation
      try {
        await user.sendEmailVerification();
      } catch (e) {
        debugPrint('[sendEmailVerification error]: $e');
      }

      try {
        final assignedCode = await ensurePlayerCode(user.uid);
        return profile.copyWith(playerCode: assignedCode);
      } catch (_) {
        return profile;
      }
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e), e.code);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw AuthFailure('An unexpected error occurred: $e');
    }
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        try {
          final docRef = _firestore.collection('users').doc(user.uid);
          final doc = await docRef.get();
          if (!doc.exists) {
            final profile = UserProfile(
              id: user.uid,
              name: user.displayName ?? cleanEmail.split('@').first,
              email: cleanEmail,
              role: 'All-rounder',
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );
            await docRef.set(profile.toFirestore());
            try {
              await ensurePlayerCode(user.uid);
            } catch (_) {}
          }
        } catch (e) {
          debugPrint('[signInWithEmail ensureProfile error]: $e');
        }
      }
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e), e.code);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw AuthFailure('An unexpected error occurred: $e');
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Do not reveal whether an email exists
      if (e.code == 'user-not-found') {
        return;
      }
      throw AuthFailure(_mapFirebaseAuthError(e), e.code);
    } catch (e) {
      throw AuthFailure('An unexpected error occurred: $e');
    }
  }

  Future<void> reloadCurrentUser() async {
    await _auth.currentUser?.reload();
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  bool get isEmailVerified {
    final user = _auth.currentUser;
    if (user == null) return false;
    if (user.providerData.any((p) => p.providerId == 'google.com')) return true;
    return user.emailVerified;
  }

  bool get isGoogleLinked {
    return _auth.currentUser?.providerData.any((p) => p.providerId == 'google.com') ?? false;
  }

  Future<void> linkWithGoogle() async {
    try {
      try {
        await GoogleSignIn.instance.initialize(
          serverClientId: AppConfig.googleServerClientId,
        );
      } catch (_) {}

      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final user = _auth.currentUser;
      if (user == null) {
        throw const AuthFailure('No signed in user to link account.');
      }
      await user.linkWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use') {
        throw const AuthFailure(
          'This Google account is already linked to another profile.',
          'credential-already-in-use',
        );
      }
      throw AuthFailure(_mapFirebaseAuthError(e), e.code);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure('Google sign-in was cancelled.', 'sign_in_canceled');
      }
      throw AuthFailure('Google sign-in error: ${e.description ?? e.code.name}');
    } on PlatformException catch (e) {
      final message = e.message?.toLowerCase() ?? '';
      final details = e.details?.toString().toLowerCase() ?? '';

      if (e.code == 'sign_in_canceled' || message.contains('canceled') || message.contains('cancelled')) {
        throw const AuthFailure('Google sign-in was cancelled.', 'sign_in_canceled');
      }
      if (e.code == 'network_error' || message.contains('network') || details.contains('network')) {
        throw const AuthFailure('Network error. Check your internet connection and retry.', 'network_error');
      }
      if (e.code == '10' || message.contains('10') || message.contains('developer_error') || details.contains('10')) {
        throw const AuthFailure(
          'Google Sign-in configuration error (ApiException 10). Missing SHA-1 fingerprint in Firebase Console.',
          '10',
        );
      }
      throw AuthFailure('Google sign-in error: ${e.message ?? e.code}', e.code);
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw AuthFailure('Failed to link Google account: $e');
    }
  }

  Future<UserProfile> signInWithGoogle() async {
    try {
      // Ensure GoogleSignIn is initialized with serverClientId
      try {
        await GoogleSignIn.instance.initialize(
          serverClientId: AppConfig.googleServerClientId,
        );
      } catch (_) {}

      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) {
        throw const AuthFailure('Failed to authenticate with Google.');
      }

      // Check or create users/{uid} document
      final userDocRef = _firestore.collection('users').doc(user.uid);
      final userDoc = await userDocRef.get();

      if (!userDoc.exists) {
        final newProfile = UserProfile(
          id: user.uid,
          name: user.displayName ?? googleUser.displayName ?? 'Cricketer',
          email: user.email ?? googleUser.email,
          avatarUrl: user.photoURL ?? googleUser.photoUrl,
          role: 'All-rounder',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await userDocRef.set(newProfile.toFirestore());
        try {
          final assignedCode = await ensurePlayerCode(user.uid);
          return newProfile.copyWith(playerCode: assignedCode);
        } catch (_) {
          return newProfile;
        }
      } else {
        var profile = UserProfile.fromFirestore(userDoc);
        if (profile.playerCode == null) {
          try {
            final assignedCode = await ensurePlayerCode(user.uid);
            profile = profile.copyWith(playerCode: assignedCode);
          } catch (_) {}
        }
        return profile;
      }
    } on GoogleSignInException catch (e, stack) {
      if (kDebugMode) {
        debugPrint('[GoogleSignInException] code: ${e.code}, description: ${e.description}');
        DebugErrorCollector.record(
          source: 'GoogleSignIn',
          error: e.description ?? e.toString(),
          code: e.code.name,
          type: 'GoogleSignInException',
          stackTrace: stack,
        );
      }
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure('Sign-in cancelled.', '12501', 'GoogleSignInException');
      }
      throw AuthFailure(
        'Google sign-in error: ${e.description ?? e.code.name}',
        e.code.name,
        'GoogleSignInException',
        e,
      );
    } on PlatformException catch (e, stack) {
      if (kDebugMode) {
        debugPrint('[PlatformException GoogleSignIn] code: ${e.code}, message: ${e.message}, details: ${e.details}');
        DebugErrorCollector.record(
          source: 'GoogleSignIn',
          error: e.message ?? e.toString(),
          code: e.code,
          type: 'PlatformException',
          stackTrace: stack,
        );
      }
      final message = e.message?.toLowerCase() ?? '';
      final details = e.details?.toString().toLowerCase() ?? '';

      if (e.code == '12501' || e.code == 'sign_in_canceled' || message.contains('canceled') || message.contains('cancelled')) {
        throw const AuthFailure('Sign-in cancelled.', '12501', 'PlatformException');
      }
      if (e.code == '12500' || message.contains('12500') || details.contains('12500')) {
        throw AuthFailure(
          'Google Play Services error (ApiException 12500). Please update Google Play Services and try again.',
          '12500',
          'PlatformException',
          e,
        );
      }
      if (e.code == 'network_error' || message.contains('network') || details.contains('network')) {
        throw AuthFailure(
          'Network error. Please check your internet connection.',
          'network_error',
          'PlatformException',
          e,
        );
      }
      if (e.code == '10' || message.contains('10') || message.contains('developer_error') || details.contains('10')) {
        throw AuthFailure(
          'Google Sign-In configuration error (ApiException 10). Please ensure SHA-1 fingerprint is added in Firebase Console.',
          '10',
          'PlatformException',
          e,
        );
      }
      throw AuthFailure('Google sign-in error: ${e.message ?? e.code}', e.code, 'PlatformException', e);
    } on FirebaseAuthException catch (e, stack) {
      if (kDebugMode) {
        debugPrint('[FirebaseAuthException GoogleSignIn] code: ${e.code}, message: ${e.message}');
        DebugErrorCollector.record(
          source: 'FirebaseAuth',
          error: e.message ?? e.toString(),
          code: e.code,
          type: 'FirebaseAuthException',
          stackTrace: stack,
        );
      }
      throw AuthFailure(_mapFirebaseAuthError(e), e.code, 'FirebaseAuthException', e);
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('[Unexpected GoogleSignIn error] $e');
        DebugErrorCollector.record(
          source: 'GoogleSignInUnexpected',
          error: e.toString(),
          type: e.runtimeType.toString(),
          stackTrace: stack,
        );
      }
      if (e is AuthFailure) rethrow;
      throw AuthFailure('Google sign-in failed: $e', null, e.runtimeType.toString(), e);
    }
  }

  Future<UserProfile?> fetchUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;

      String? phone;
      try {
        final contactDoc = await _firestore
            .collection('users')
            .doc(uid)
            .collection('private')
            .doc('contact')
            .get();
        if (contactDoc.exists) {
          phone = contactDoc.data()?['phone'] as String?;
        }
      } catch (_) {}

      var profile = UserProfile.fromFirestore(doc, phone);
      if (profile.playerCode == null && _auth.currentUser?.uid == uid) {
        try {
          final assigned = await ensurePlayerCode(uid);
          profile = profile.copyWith(playerCode: assigned);
        } catch (e) {
          debugPrint('[ensurePlayerCode error in fetchUserProfile]: $e');
        }
      }
      return profile;
    } catch (e) {
      debugPrint('[fetchUserProfile error]: $e');
      return null;
    }
  }

  /// Ensures user has a player_code inside a transaction, writing to player_codes/{code} and users/{uid}.
  Future<String> ensurePlayerCode(String uid) async {
    // 1. Check local cache first
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('cached_player_code_$uid');
      if (cached != null && cached.isNotEmpty) {
        return cached;
      }
    } catch (_) {}

    final userRef = _firestore.collection('users').doc(uid);
    const maxAttempts = 8;

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final candidate = CodeUtils.generatePlayerCode();
      final codeRef = _firestore.collection('player_codes').doc(candidate);

      final ops = [
        FirestoreOp(path: 'users/$uid', type: 'get'),
        FirestoreOp(path: 'player_codes/$candidate', type: 'get'),
        FirestoreOp(
          path: 'player_codes/$candidate',
          type: 'set',
          payload: {'uid': uid},
        ),
        FirestoreOp(
          path: 'users/$uid',
          type: 'update',
          payload: {'player_code': candidate},
        ),
      ];

      try {
        final assignedCode = await guardFirestore<String>(
          operation: 'ensurePlayerCode (txn)',
          path: 'users/$uid',
          operations: ops,
          call: () => _firestore.runTransaction<String>((txn) async {
            // Read users/{uid} first
            final uSnap = await txn.get(userRef);
            final currentCode = uSnap.data()?['player_code'] as String?;
            if (currentCode != null && currentCode.isNotEmpty) {
              return currentCode; // Return existing, write nothing
            }

            // Check candidate does not exist
            final codeSnap = await txn.get(codeRef);
            if (codeSnap.exists) {
              throw Exception('Collision');
            }

            // Write player_codes and users
            txn.set(codeRef, {
              'uid': uid,
              'created_at': FieldValue.serverTimestamp(),
            });
            txn.update(userRef, {
              'player_code': candidate,
              'updatedAt': FieldValue.serverTimestamp(),
            });
            return candidate;
          }),
        );

        // Cache locally once known
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('cached_player_code_$uid', assignedCode);
        } catch (_) {}

        return assignedCode;
      } catch (e) {
        if (e.toString().contains('Collision') && attempt < maxAttempts - 1) {
          continue;
        }
        if (attempt == maxAttempts - 1) rethrow;
      }
    }
    throw const AuthFailure('Failed to allocate unique player code. Please retry.');
  }

  /// Look up player public info by unique Player ID (e.g. "CS-7K3M9Q").
  /// Never exposes phone numbers or emails.
  Future<Map<String, dynamic>?> lookupPlayerByCode(String rawCode) async {
    final normalized = CodeUtils.normalizePlayerCode(rawCode);
    final codeDoc =
        await _firestore.collection('player_codes').doc(normalized).get();
    if (!codeDoc.exists) return null;
    final uid = codeDoc.data()?['uid'] as String?;
    if (uid == null) return null;
    final userDoc = await _firestore.collection('users').doc(uid).get();
    if (!userDoc.exists) return null;
    final data = userDoc.data() ?? {};
    return {
      'uid': uid,
      'name': data['name'] as String? ?? 'Player',
      'role': data['role'] as String? ?? 'All-rounder',
      'avatarUrl': data['avatarUrl'] as String?,
      'playerCode': normalized,
    };
  }

  Future<void> updateUserProfile(UserProfile profile) async {
    try {
      await _firestore
          .collection('users')
          .doc(profile.id)
          .update(profile.toFirestore());

      if (profile.phone != null) {
        await _firestore
            .collection('users')
            .doc(profile.id)
            .collection('private')
            .doc('contact')
            .set({
          'phone': profile.phone!.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      throw AuthFailure('Failed to update profile: $e');
    }
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  Future<void> reauthenticateWithPassword(String password) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw const AuthFailure('No signed-in user found.');
    }
    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(cred);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e), e.code);
    } catch (e) {
      throw AuthFailure('Re-authentication failed: $e');
    }
  }

  Future<void> reauthenticateWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure('No signed-in user found.');
    }
    try {
      try {
        await GoogleSignIn.instance.initialize(
          serverClientId: AppConfig.googleServerClientId,
        );
      } catch (_) {}
      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final cred = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      await user.reauthenticateWithCredential(cred);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure('Google sign-in was cancelled.', 'sign_in_canceled');
      }
      throw AuthFailure('Google sign-in error: ${e.description ?? e.code.name}');
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e), e.code);
    } catch (e) {
      throw AuthFailure('Re-authentication failed: $e');
    }
  }

  Future<void> deleteAccount({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final uid = user.uid;

    try {
      // 1. Re-authenticate if credentials provided
      final isGoogleUser = user.providerData.any((p) => p.providerId == 'google.com');
      if (password != null && password.isNotEmpty) {
        try {
          await reauthenticateWithPassword(password);
        } catch (_) {}
      } else if (isGoogleUser) {
        try {
          await reauthenticateWithGoogle();
        } catch (_) {}
      }

      // 2. Fetch Player Code before deleting user document
      String? playerCode;
      try {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        playerCode = userDoc.data()?['player_code'] as String?;
      } catch (e) {
        debugPrint('Warning: unable to fetch player code before deletion: $e');
      }

      // 3. Administered Teams: Transfer admin if other members exist, delete if empty
      try {
        final ownedTeams = await _firestore
            .collection('teams')
            .where('admin_uid', isEqualTo: uid)
            .get();
        for (final teamDoc in ownedTeams.docs) {
          final playersSnap = await teamDoc.reference.collection('players').get();
          final otherPlayers = playersSnap.docs.where((d) => d.id != uid).toList();
          if (otherPlayers.isNotEmpty) {
            final newAdminUid = otherPlayers.first.data()['user_id']?.toString() ?? otherPlayers.first.id;
            await teamDoc.reference.update({'admin_uid': newAdminUid});
          } else {
            await teamDoc.reference.delete();
          }
        }
      } catch (e) {
        debugPrint('Warning: failed during team administration cleanup: $e');
      }

      // 4. Organized Tournaments: Complete or cancel
      try {
        final organizedTournaments = await _firestore
            .collection('tournaments')
            .where('organizer_uid', isEqualTo: uid)
            .get();
        for (final tournDoc in organizedTournaments.docs) {
          final currentStatus = tournDoc.data()['status']?.toString();
          if (currentStatus == 'draft') {
            await tournDoc.reference.delete();
          } else {
            await tournDoc.reference.update({'status': 'completed'});
          }
        }
      } catch (e) {
        debugPrint('Warning: failed during tournament cleanup: $e');
      }

      // 4b. Grounds & Bookings cleanup
      try {
        final ownedGrounds = await _firestore
            .collection('grounds')
            .where('owner_uid', isEqualTo: uid)
            .get();
        for (final gDoc in ownedGrounds.docs) {
          await gDoc.reference.update({
            'is_active': false,
            'verification_level': 'suspended',
          });
        }
      } catch (e) {
        debugPrint('Warning: failed during ground deactivation: $e');
      }

      try {
        await _firestore.collection('ground_applications').doc(uid).delete();
      } catch (e) {
        debugPrint('Warning: failed to delete ground application: $e');
      }

      try {
        final futureBookings = await _firestore
            .collection('bookings')
            .where('user_id', isEqualTo: uid)
            .get();
        for (final bDoc in futureBookings.docs) {
          final bData = bDoc.data();
          final bStatus = bData['status']?.toString();
          if (bStatus == 'pending' || bStatus == 'confirmed') {
            await bDoc.reference.update({
              'status': 'cancelled',
              'cancel_reason': 'User account deleted',
            });
            final groundId = bData['ground_id']?.toString();
            final dateIso = bData['date']?.toString();
            final startTime = bData['start_time']?.toString();
            if (groundId != null && dateIso != null && startTime != null) {
              final slotKey = '${dateIso.replaceAll('-', '')}_${startTime.replaceAll(':', '')}';
              await _firestore
                  .collection('grounds')
                  .doc(groundId)
                  .collection('booked_slots')
                  .doc(slotKey)
                  .delete();
            }
          }
        }
      } catch (e) {
        debugPrint('Warning: failed during bookings cancellation: $e');
      }

      // 5. Delete user doc, player code, subcollections, memberships safely
      try {
        await _firestore.collection('users').doc(uid).delete();
      } catch (e) {
        debugPrint('Warning: failed to delete user doc: $e');
      }

      if (playerCode != null && playerCode.isNotEmpty) {
        try {
          await _firestore.collection('player_codes').doc(playerCode).delete();
        } catch (e) {
          debugPrint('Warning: failed to delete player code: $e');
        }
      }

      try {
        await _firestore.collection('users').doc(uid).collection('private').doc('contact').delete();
      } catch (_) {}

      try {
        final followedSnap = await _firestore.collection('users').doc(uid).collection('followed_matches').get();
        for (final doc in followedSnap.docs) {
          try {
            await doc.reference.delete();
          } catch (_) {}
        }
      } catch (e) {
        debugPrint('Warning: failed to clear followed_matches: $e');
      }

      try {
        final notifSnap = await _firestore.collection('users').doc(uid).collection('notifications').get();
        for (final doc in notifSnap.docs) {
          try {
            await doc.reference.delete();
          } catch (_) {}
        }
      } catch (e) {
        debugPrint('Warning: failed to clear notifications: $e');
      }

      try {
        final memberships = await _firestore.collectionGroup('players').where('user_id', isEqualTo: uid).get();
        for (final doc in memberships.docs) {
          try {
            await doc.reference.delete();
          } catch (_) {}
        }
      } catch (e) {
        debugPrint('Warning: failed to clear team player memberships: $e');
      }

      try {
        final joinReqs = await _firestore.collectionGroup('join_requests').where('user_id', isEqualTo: uid).get();
        for (final doc in joinReqs.docs) {
          try {
            await doc.reference.delete();
          } catch (_) {}
        }
      } catch (e) {
        debugPrint('Warning: failed to clear join requests: $e');
      }

      // 6. Delete Firebase Auth user after data is safely cleaned up
      try {
        await user.delete();
      } on FirebaseAuthException catch (e) {
        debugPrint('FirebaseAuthException during user.delete: ${e.code} - ${e.message}');
        // If operation requires recent login or auth fails, proceed to sign out completely
      } catch (e) {
        debugPrint('Warning: failed during user.delete: $e');
      }

      // 7. Always sign out auth and Google/local session to ensure redirect to /auth
      try {
        await _auth.signOut();
      } catch (_) {}

      try {
        await GoogleSignIn.instance.signOut();
      } catch (e) {
        debugPrint('Warning: failed to sign out google during account deletion: $e');
      }
    } on FirebaseAuthException catch (e) {
      try {
        await _auth.signOut();
      } catch (_) {}
      throw AuthFailure(_mapFirebaseAuthError(e), e.code);
    } catch (e) {
      try {
        await _auth.signOut();
      } catch (_) {}
      if (e is AuthFailure) rethrow;
      throw AuthFailure('Failed to delete account: $e');
    }
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email. Please check your email or sign up.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email. Try signing in with Google or resetting your password.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Please use at least 8 characters with letters and numbers.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again in a few minutes.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection and try again.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with this email using a different sign-in method. Please sign in with your email and password first, then link Google from your Profile.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in the Firebase Console.';
      default:
        return e.message ?? 'An authentication error occurred.';
    }
  }
}
