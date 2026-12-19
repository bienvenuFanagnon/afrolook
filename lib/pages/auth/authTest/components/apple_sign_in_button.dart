import 'package:afrotok/pages/auth/authTest/components/google_sign_in_button.dart';
import 'package:afrotok/services/auth/apple_auth_service.dart';
import 'package:flutter/material.dart';

/// Parcours « Continuer avec Apple » : même suite que Google (profil existant → connexion, sinon création du profil).
class AppleAuthFlow {
  AppleAuthFlow._();

  /// Retourne `true` si une navigation a été lancée (connexion ou création de profil).
  static Future<bool> start(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final cred = await AppleAuthService.signIn();
      final user = cred?.user;
      if (user == null) return false; // annulé
      if (!context.mounted) return false;
      return await GoogleAuthFlow.finish(context, user);
    } catch (e) {
      debugPrint('Connexion Apple : $e');
      final msg = AppleAuthService.messageFor(e);
      if (msg.isNotEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700, duration: const Duration(seconds: 6)));
      }
      return false;
    }
  }
}

/// Bouton noir « Continuer avec Apple » (charte Apple : fond noir, logo et texte blancs ; fond blanc contour noir en thème sombre).
class AppleSignInButton extends StatefulWidget {
  const AppleSignInButton({Key? key}) : super(key: key);

  @override
  State<AppleSignInButton> createState() => _AppleSignInButtonState();
}

class _AppleSignInButtonState extends State<AppleSignInButton> {
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await AppleAuthFlow.start(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AppleAuthService.isAvailable) return const SizedBox.shrink();
    final en = Localizations.localeOf(context).languageCode == 'en';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? Colors.white : Colors.black;
    final fg = dark ? Colors.black : Colors.white;
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _busy ? null : _tap,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withOpacity(0.7),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        ),
        child: _busy
            ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 22), // patch Android : bouton jamais affiché, glyphe absent de la police de la version installée
                  const SizedBox(width: 12),
                  Text(en ? 'Continue with Apple' : 'Continuer avec Apple', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: fg)),
                ],
              ),
      ),
    );
  }
}
