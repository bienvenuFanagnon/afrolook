import 'dart:io' show Platform;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Connexion / inscription avec Apple (« Se connecter avec Apple »), par le fournisseur Firebase.
///
/// Comme pour Google ([GoogleAuthService]), Apple ne fait que prouver l'identité : le profil Afrolook reste à créer
/// (voir `GoogleAuthFlow`). L'adresse e-mail peut être masquée par Apple (adresse relais `privaterelay.appleid.com`).
class AppleAuthService {
  AppleAuthService._();

  /// Apple sur Android et sur le web demande une configuration de plus dans la console Firebase (identifiant de service, clé).
  /// Tant qu'elle n'est pas faite, le bouton n'est proposé que sur iPhone. À passer à `true` une fois la console configurée.
  static const bool onAndroid = false;

  static bool get isAvailable {
    if (kIsWeb) return false;
    if (defaultTargetPlatform == TargetPlatform.iOS) return true;
    return onAndroid && defaultTargetPlatform == TargetPlatform.android;
  }

  /// Ouvre la fenêtre Apple puis connecte Firebase. Retourne `null` si la personne annule.
  static Future<UserCredential?> signIn() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    try {
      return await FirebaseAuth.instance.signInWithProvider(provider);
    } on FirebaseAuthException catch (e) {
      if (_isCancel(e)) return null;
      rethrow;
    }
  }

  static bool _isCancel(FirebaseAuthException e) {
    final c = e.code.toLowerCase();
    final m = (e.message ?? '').toLowerCase();
    return c.contains('cancel') || c == 'web-context-canceled' || c == 'web-context-cancelled' || m.contains('canceled') || m.contains('cancelled') || m.contains('error 1001');
  }

  /// Le compte Firebase connecté vient-il d'Apple ?
  static bool isAppleAccount([User? user]) {
    final u = user ?? FirebaseAuth.instance.currentUser;
    return u != null && u.providerData.any((p) => p.providerId == 'apple.com');
  }

  /// Exigence Apple : à la suppression d'un compte « Se connecter avec Apple », l'autorisation donnée à l'application est retirée.
  /// Apple redemande une confirmation pour fournir le code nécessaire. Retourne `true` si la reconnexion a eu lieu ;
  /// un refus ou une erreur ne bloque jamais la suppression (la demande de suppression suit son cours).
  static Future<bool> reauthenticateAndRevoke() async {
    if (kIsWeb || !Platform.isIOS) return false;
    try {
      final u = FirebaseAuth.instance.currentUser;
      if (u == null || !isAppleAccount(u)) return false;
      final cred = await u.reauthenticateWithProvider(AppleAuthProvider());
      final code = cred.additionalUserInfo?.authorizationCode;
      if (code != null) await FirebaseAuth.instance.revokeTokenWithAuthorizationCode(code);
      return true;
    } catch (e) {
      debugPrint('Révocation Apple impossible : $e');
      return false;
    }
  }

  /// Message lisible pour une erreur de connexion Apple (vide = rien à afficher).
  static String messageFor(Object e) {
    if (e is FirebaseAuthException) {
      if (_isCancel(e)) return '';
      switch (e.code) {
        case 'account-exists-with-different-credential':
          return 'Cette adresse e-mail a déjà un compte. Connectez-vous avec votre e-mail et votre mot de passe.';
        case 'user-disabled':
          return "Ce compte a été supprimé. Il sera effacé définitivement sous 15 jours. En cas d'erreur, contactez-nous : officiel.afrolook@gmail.com";
        case 'network-request-failed':
          return 'Pas de connexion internet. Réessayez.';
        case 'operation-not-allowed':
          return "La connexion avec Apple n'est pas encore activée. Utilisez votre e-mail.";
      }
    }
    return 'Connexion avec Apple impossible pour le moment. Réessayez ou utilisez votre e-mail.';
  }
}
