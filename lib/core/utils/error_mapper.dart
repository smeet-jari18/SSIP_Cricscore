import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class ErrorMapper {
  /// Maps any exception/error into a friendly, localized user-facing message.
  static String map(BuildContext context, Object? error) {
    final l10n = AppLocalizations.of(context);
    final fallbackGeneric = l10n?.errorGeneric ?? 'Something went wrong. Please try again.';
    final networkMsg = l10n?.errorNetwork ?? 'Network error. Please check your internet connection.';
    final timeoutMsg = l10n?.errorTimedOut ?? 'Request timed out (10s)';

    if (error == null) return fallbackGeneric;

    if (error is TimeoutException) {
      return timeoutMsg;
    }

    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'No user found with this email.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Invalid email or password.';
        case 'email-already-in-use':
          return 'An account already exists with this email.';
        case 'weak-password':
          return 'Password is too weak (min 8 characters).';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'network-request-failed':
          return networkMsg;
        case 'requires-recent-login':
          return 'Please sign in again before performing this action.';
        case 'account-exists-with-different-credential':
          return 'An account already exists with the same email using a different login method.';
        default:
          return error.message ?? fallbackGeneric;
      }
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'unavailable':
        case 'deadline-exceeded':
          return networkMsg;
        case 'permission-denied':
          return 'You do not have permission to perform this action.';
        default:
          return error.message ?? fallbackGeneric;
      }
    }

    final errStr = error.toString().toLowerCase();
    if (errStr.contains('socketexception') ||
        errStr.contains('network') ||
        errStr.contains('clientexception') ||
        errStr.contains('connection failed') ||
        errStr.contains('offline')) {
      return networkMsg;
    }

    if (errStr.contains('timeout')) {
      return timeoutMsg;
    }

    return fallbackGeneric;
  }
}

