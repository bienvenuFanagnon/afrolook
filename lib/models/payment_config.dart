// models/payment_config.dart
import 'package:flutter/material.dart';

class PaymentConfig {
  final String countryCode;
  final String countryName;
  final String phoneCode; // ex: "228" pour Togo
  final int phoneLength; // nombre de chiffres après l'indicatif
  final List<PaymentMethod> paymentMethods;
  final bool isActive;

  PaymentConfig({
    required this.countryCode,
    required this.countryName,
    required this.phoneCode,
    required this.phoneLength,
    required this.paymentMethods,
    this.isActive = true,
  });

  // Configuration pour le TOGO
  static PaymentConfig get togo => PaymentConfig(
    countryCode: 'TG',
    countryName: 'Togo',
    phoneCode: '228',
    phoneLength: 8,
    paymentMethods: [
      PaymentMethod(code: 'pispi_tg', name: 'PI-SPI', icon: Icons.bolt_rounded, isAlias: true),
      PaymentMethod(code: 'moov_tg',     name: 'MOOV TG',   icon: Icons.phone_android),
      PaymentMethod(code: 'togocom_tg', name: 'YAS TG',   icon: Icons.phone_iphone),
    ],
  );

  // Configuration pour le BÉNIN
  static PaymentConfig get benin => PaymentConfig(
    countryCode: 'BJ',
    countryName: 'Bénin',
    phoneCode: '229',
    phoneLength: 8,
    paymentMethods: [
      PaymentMethod(code: 'pispi_bj', name: 'PI-SPI', icon: Icons.bolt_rounded, isAlias: true),
      PaymentMethod(code: 'mtn',        name: 'MTN Bénin',     icon: Icons.phone_android),
      PaymentMethod(code: 'moov',       name: 'MOOV Bénin',    icon: Icons.phone_iphone),
      PaymentMethod(code: 'celtiis_bj', name: 'CELTIIS Bénin', icon: Icons.phone_android),
      PaymentMethod(code: 'coris',      name: 'CORIS Bénin',   icon: Icons.account_balance),
    ],
  );

  // Configuration pour la CÔTE D'IVOIRE
  static PaymentConfig get coteIvoire => PaymentConfig(
    countryCode: 'CI',
    countryName: 'Côte d\'Ivoire',
    phoneCode: '225',
    phoneLength: 10,
    paymentMethods: [
      PaymentMethod(code: 'pispi_ci', name: 'PI-SPI', icon: Icons.bolt_rounded, isAlias: true),
      PaymentMethod(code: 'mtn_ci',    name: 'MTN CI',    icon: Icons.phone_android),
      PaymentMethod(code: 'moov_ci',   name: 'MOOV CI',   icon: Icons.phone_iphone),
      PaymentMethod(code: 'wave_ci',   name: 'WAVE CI',   icon: Icons.waves),
      PaymentMethod(code: 'orange_ci', name: 'ORANGE CI', icon: Icons.phone_android),
    ],
  );

  // Configuration pour le CONGO BRAZZAVILLE
  static PaymentConfig get congo => PaymentConfig(
    countryCode: 'CG',
    countryName: 'Congo Brazzaville',
    phoneCode: '242',
    phoneLength: 9,
    paymentMethods: [
      PaymentMethod(code: 'mtn_cg', name: 'MTN Congo', icon: Icons.phone_android),
    ],
  );

  // Configuration pour le SÉNÉGAL
  static PaymentConfig get senegal => PaymentConfig(
    countryCode: 'SN',
    countryName: 'Sénégal',
    phoneCode: '221',
    phoneLength: 9,
    paymentMethods: [
      PaymentMethod(code: 'pispi_sn', name: 'PI-SPI', icon: Icons.bolt_rounded, isAlias: true),
      PaymentMethod(code: 'orange_sn', name: 'ORANGE SN', icon: Icons.phone_android),
      PaymentMethod(code: 'wave_sn',   name: 'WAVE SN',   icon: Icons.waves),
      PaymentMethod(code: 'free_sn',   name: 'FREE SN',   icon: Icons.phone_iphone),
    ],
  );

  // Configuration pour le BURKINA FASO
  static PaymentConfig get burkinaFaso => PaymentConfig(
    countryCode: 'BF',
    countryName: 'Burkina Faso',
    phoneCode: '226',
    phoneLength: 8,
    paymentMethods: [
      PaymentMethod(code: 'pispi_bf', name: 'PI-SPI', icon: Icons.bolt_rounded, isAlias: true),
      PaymentMethod(code: 'moov_bf',   name: 'Moov BF',   icon: Icons.phone_android),
      PaymentMethod(code: 'orange_bf', name: 'Orange BF', icon: Icons.phone_iphone),
      PaymentMethod(code: 'wave_bf',   name: 'Wave BF',   icon: Icons.waves),
    ],
  );

  // Configuration pour le MALI
  static PaymentConfig get mali => PaymentConfig(
    countryCode: 'ML',
    countryName: 'Mali',
    phoneCode: '223',
    phoneLength: 8,
    paymentMethods: [
      PaymentMethod(code: 'pispi_ml', name: 'PI-SPI', icon: Icons.bolt_rounded, isAlias: true),
      PaymentMethod(code: 'orange_ml',   name: 'Orange Mali',   icon: Icons.phone_android),
      PaymentMethod(code: 'mobicash_ml', name: 'Mobicash Mali', icon: Icons.phone_iphone),
    ],
  );

  // Configuration pour le NIGER (PI-SPI seulement)
  static PaymentConfig get niger => PaymentConfig(
    countryCode: 'NE',
    countryName: 'Niger',
    phoneCode: '227',
    phoneLength: 8,
    paymentMethods: [
      PaymentMethod(code: 'pispi_ne', name: 'PI-SPI', icon: Icons.bolt_rounded, isAlias: true),
    ],
  );

  // Configuration pour la GUINÉE-BISSAU (PI-SPI seulement)
  static PaymentConfig get guineeBissau => PaymentConfig(
    countryCode: 'GW',
    countryName: 'Guinée-Bissau',
    phoneCode: '245',
    phoneLength: 9,
    paymentMethods: [
      PaymentMethod(code: 'pispi_gw', name: 'PI-SPI', icon: Icons.bolt_rounded, isAlias: true),
    ],
  );

  // Liste de tous les pays actifs pour dépôt et retrait.
  // L'admin contrôle opérateur par opérateur ce qui est activé (isPayinEnabled / isPayoutEnabled).
  static List<PaymentConfig> get activeCountries => [
    togo,
    burkinaFaso,
    mali,
    benin,
    coteIvoire,
    congo,
    senegal,
    niger,
    guineeBissau,
  ];

  // Validation du numéro selon le pays
  String? validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Veuillez entrer votre numéro de retrait';
    }

    // Nettoyer le numéro
    String cleaned = value.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // Si le numéro commence déjà par l'indicatif
    if (cleaned.startsWith(phoneCode)) {
      if (cleaned.length == phoneCode.length + phoneLength &&
          RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
        return null;
      }
      return 'Numéro invalide. Format: $phoneCode suivi de $phoneLength chiffres';
    }

    // Si l'utilisateur a saisi sans indicatif
    if (cleaned.length == phoneLength && RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
      return null; // Sera auto-complété
    }

    return 'Format invalide. Utilisez $phoneCode suivi de $phoneLength chiffres';
  }

  /// Pays de l'UEMOA où PI-SPI (paiement instantané de la BCEAO) est proposé : le retrait se fait vers l'ALIAS de la personne
  /// (son numéro de téléphone avec l'indicatif, ou son adresse de paiement PI-SPI).
  static bool isAliasText(String v) => RegExp(r'^\+?[0-9]+$').hasMatch(v.replaceAll(RegExp(r'[\s\-\(\)]'), ''));

  /// Valide un alias PI-SPI : numéro du pays (avec ou sans indicatif) ou adresse de paiement (lettres, chiffres, . _ - @, 3 à 64 caractères).
  String? validateAlias(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Veuillez entrer votre alias PI-SPI';
    if (isAliasText(v)) return validatePhoneNumber(v.replaceAll('+', ''));
    if (RegExp(r'^[A-Za-z0-9._@-]{3,64}$').hasMatch(v)) return null;
    return 'Alias invalide : ton numéro avec indicatif ou ton adresse de paiement PI-SPI';
  }

  /// Alias à envoyer : numéro complet avec indicatif, ou adresse de paiement telle quelle.
  String formatAlias(String value) {
    final v = value.trim();
    return isAliasText(v) ? formatPhoneNumber(v.replaceAll('+', '')) : v;
  }

  String formatPhoneNumber(String number) {
    String cleaned = number.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (!cleaned.startsWith(phoneCode) && cleaned.length == phoneLength) {
      return '$phoneCode$cleaned';
    }
    return cleaned;
  }
}

class PaymentMethod {
  final String code;
  final String name;
  final IconData icon;
  /// PI-SPI : on demande l'alias (numéro ou adresse de paiement), pas un numéro Mobile Money.
  final bool isAlias;

  PaymentMethod({
    required this.code,
    required this.name,
    required this.icon,
    this.isAlias = false,
  });
}