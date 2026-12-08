import 'package:flutter/material.dart';

/// Hệ thống màu chuẩn (Design Tokens) cho Đồ án tốt nghiệp
class AppColors {
  AppColors._();

  // ==========================================
  // 1. PRIMARY PALETTE
  // ==========================================
  static const Color primary25 = Color(0xFFE7F6ED);
  static const Color primary50 = Color(0xFFDCF1E0);
  static const Color primary100 = Color(0xFFCCF4DC);
  static const Color primary200 = Color(0xFF9DE8B8);
  static const Color primary300 = Color(0xFF72D391);
  static const Color primary400 = Color(0xFF52C87A);
  static const Color primary500 = Color(0xFF59B070); // Figma Primary/500
  static const Color primary600 = Color(0xFF418A54);
  static const Color primary700 = Color(0xFF1E713B);
  static const Color primary800 = Color(0xFF20623F);
  static const Color primary900 = Color(0xFF1F4524);

  // ==========================================
  // 2. GREYSCALE PALETTE
  // ==========================================
  static const Color grey0 = Color(0xFFFFFFFF);
  static const Color grey5 = Color(0xFFFBFCFE);
  static const Color grey25 = Color(0xFFF4F7FB);
  static const Color grey50 = Color(0xFFEDF1F6);
  static const Color grey100 = Color(0xFFE4E9F0);
  static const Color grey200 = Color(0xFFDBE2EB);
  static const Color grey300 = Color(0xFFCCD6E0);
  static const Color grey400 = Color(0xFFC6D0DE);
  static const Color grey500 = Color(0xFF7B8799);
  static const Color grey600 = Color(0xFF828FA1);
  static const Color grey700 = Color(0xFF657482);
  static const Color grey800 = Color(0xFF5B6574);
  static const Color grey900 = Color(0xFF1A2029);

  // ==========================================
  // 3. ALERT / SUCCESS
  // ==========================================
  static const Color success0 = Color(0xFFEDFAF0);
  static const Color success25 = Color(0xFFA2F3AA);
  static const Color success50 = Color(0xFF35E757);
  static const Color success100 = Color(0xFF04B129);
  static const Color success200 = Color(0xFF09721A);
  static const Color success300 = Color(0xFF0A5E21);

  // ==========================================
  // 4. ALERT / ERROR
  // ==========================================
  static const Color error0 = Color(0xFFFDF2F3);
  static const Color error25 = Color(0xFFFCD0D2);
  static const Color error50 = Color(0xFFFF807B);
  static const Color error100 = Color(0xFFEF3D37);
  static const Color error200 = Color(0xFFB22B23);
  static const Color error300 = Color(0xFF8E1E1D);

  // ==========================================
  // 5. ALERT / WARNING
  // ==========================================
  static const Color warning0 = Color(0xFFFFF7EA);
  static const Color warning25 = Color(0xFFFFE6B2);
  static const Color warning50 = Color(0xFFFCE247);
  static const Color warning100 = Color(0xFFF2BD00);
  static const Color warning200 = Color(0xFFE28F01);
  static const Color warning300 = Color(0xFFC16A01);

  // ==========================================
  // 6. ADDITIONAL / OVERLAY
  // ==========================================
  static const Color overlayPopup = Color(
    0xCC14191F,
  ); // 80% opacity Greyscale 900
  static const Color strokeButtonGlass = Color(0x1AFFFFFF); // 10% white stroke

  // ==========================================
  // 7. SEMANTIC ALIASES (Ánh xạ theo vai trò)
  // ==========================================
  static const Color primary = primary500;
  static const Color primaryDark = primary700;
  static const Color primaryLight = primary50;

  // Background & Surface
  static const Color backgroundLight = grey25;
  static const Color surfaceLight = grey0;
  static const Color backgroundDark = grey900;
  static const Color surfaceDark = Color(0xFF1E242B);

  // Text
  static const Color textPrimaryLight = grey900;
  static const Color textSecondaryLight = grey800;
  static const Color textMutedLight = grey500;

  static const Color textPrimaryDark = grey0;
  static const Color textSecondaryDark = grey300;
  static const Color textMutedDark = grey500;

  // Borders
  static const Color borderLight = grey200;
  static const Color borderDark = grey800;

  // ==========================================
  // 8. NEUTRAL, MATERIAL & SCRIM UTILITIES
  // ==========================================
  static const Color transparent = Colors.transparent;
  static const Color white = grey0;
  static const Color black = Color(0xFF000000);
  static const Color black87 = Colors.black87;
  static const Color white70 = Colors.white70;
  static const Color materialRed = Colors.red;
  static const Color materialRedAccent = Colors.redAccent;
  static const Color scrimLight = Color(0x40000000);
  static const Color scrimDark = Color(0x66000000);
  static const Color blackAlpha06 = Color(0x06000000);
  static const Color blackAlpha10 = Color(0x0A000000);
  static const Color blackAlpha15 = Color(0x0F000000);
  static const Color darkScrim15 = Color(0x260D0D12);
  static const Color navyShadow06 = Color(0x0F0D2249);

  // ==========================================
  // 9. WHITE & GLASS OVERLAYS
  // ==========================================
  static const Color white10 = strokeButtonGlass;
  static const Color white11 = Color(0x1CFFFFFF);
  static const Color white14 = Color(0x24FFFFFF);
  static const Color white16 = Color(0x29FFFFFF);
  static const Color white17 = Color(0x2BFFFFFF);
  static const Color white18 = Color(0x2EFFFFFF);
  static const Color white20 = Color(0x33FFFFFF);
  static const Color white21 = Color(0x36FFFFFF);
  static const Color white22 = Color(0x38FFFFFF);
  static const Color white24 = Color(0x3DFFFFFF);
  static const Color white25 = Color(0x40FFFFFF);
  static const Color white28 = Color(0x47FFFFFF);
  static const Color white30 = Color(0x4DFFFFFF);
  static const Color white32 = Color(0x52FFFFFF);
  static const Color white34 = Color(0x57FFFFFF);
  static const Color white36 = Color(0x5CFFFFFF);
  static const Color white70Glass = Color(0xB3FFFFFF);
  static const Color white78 = Color(0xC7FFFFFF);
  static const Color white85 = Color(0xD9FFFFFF);
  static const Color white92 = Color(0xEBFFFFFF);
  static const Color white93 = Color(0xECFFFFFF);
  static const Color white96 = Color(0xF5FFFFFF);

  // ==========================================
  // 10. HERO EMERALD & FOREST GRADIENT PALETTE
  // ==========================================
  static const Color heroGradientStart = Color(0xFF1F452A);
  static const Color heroGradientMid = Color(0xFF2B6A3F);
  static const Color heroGradientEnd = Color(0xFF4FA767);
  static const Color heroTextMuted = white85;
  static const Color heroGlassBg = white18;
  static const Color heroGlassBorder = white24;
  static const Color heroGlowMint = Color(0xFFA6F0C0);
  static const Color heroGlowMint00 = Color(0x00A6F0C0);
  static const Color heroGlowMint18 = Color(0x2EA6F0C0);
  static const Color heroGlowMint20 = Color(0x33A6F0C0);
  static const Color heroGlowMint21 = Color(0x36A6F0C0);
  static const Color heroGlowMint22 = Color(0x38A6F0C0);
  static const Color heroGlowMint24 = Color(0x3DA6F0C0);
  static const Color heroGlowMint25 = Color(0x40A6F0C0);
  static const Color heroGlow47 = Color(0x479DE8B8);
  static const Color heroHalo55 = Color(0x8C9DE8B8);

  static const Color emeraldDeep950 = Color(0xFF102C1B);
  static const Color emeraldDeep900 = Color(0xFF112D1B);
  static const Color emeraldDeep850 = Color(0xFF132C1C);
  static const Color emeraldDeep800 = Color(0xFF163821);
  static const Color emeraldDeep750 = Color(0xFF184329);
  static const Color emeraldDeep700 = Color(0xFF1B3F26);
  static const Color emeraldDeep650 = Color(0xFF205434);
  static const Color emeraldDeep600 = Color(0xFF215836);
  static const Color emeraldDeep550 = Color(0xFF245E3A);
  static const Color emeraldDeep500 = Color(0xFF255B37);
  static const Color emeraldDeep450 = Color(0xFF265638);
  static const Color emeraldDeep400 = Color(0xFF2B6040);
  static const Color emeraldDeep350 = Color(0xFF337A4B);
  static const Color emeraldDeep300 = Color(0xFF357D4C);
  static const Color emeraldRich = Color(0xFF1B7239);
  static const Color emerald650 = Color(0xFF2E7D4A);
  static const Color emeraldActive = Color(0xFF2F854A);
  static const Color emeraldVibrant = Color(0xFF049228);
  static const Color emeraldForest = Color(0xFF0A5D21);
  static const Color emeraldLeaf = Color(0xFF175B2E);
  static const Color emeraldPine = Color(0xFF287C47);
  static const Color emeraldFern = Color(0xFF38A160);
  static const Color emeraldMid = Color(0xFF48A860);
  static const Color emeraldSage = Color(0xFF4B8260);
  static const Color emeraldMuted = Color(0xFF52735D);
  static const Color emeraldSoft500 = Color(0xFF53A46B);
  static const Color emeraldSoft520 = Color(0xFF54A56C);
  static const Color emeraldFresh = Color(0xFF53AC69);
  static const Color emeraldGreen600 = Color(0xFF16A34A);
  static const Color emeraldMint400 = Color(0xFF7BC494);
  static const Color emeraldMint350 = Color(0xFF8CC89E);
  static const Color emeraldMint340 = Color(0xFF8EC99F);
  static const Color emeraldMint320 = Color(0xFF8CD9A3);
  static const Color emeraldMint300 = Color(0xFF86EFAC);
  static const Color emeraldMint280 = Color(0xFF93F3AA);
  static const Color emeraldMint260 = Color(0xFF96CFA9);
  static const Color emeraldMint240 = Color(0xFF9AC9AA);
  static const Color emeraldMint220 = Color(0xFF9DD6B0);

  // ==========================================
  // 11. MINT SURFACES & SOFT GREEN BORDERS
  // ==========================================
  static const Color mint5 = Color(0xFFFBFEFC);
  static const Color mint10 = Color(0xFFFAFDFB);
  static const Color mint15 = Color(0xFFF8FCFA);
  static const Color mint20 = Color(0xFFF7FCF9);
  static const Color mint25 = Color(0xFFF6FCF8);
  static const Color mint30 = Color(0xFFF5FBF7);
  static const Color mint35 = Color(0xFFF4FAF6);
  static const Color mint40 = Color(0xFFF4FBF6);
  static const Color mint45 = Color(0xFFF3FBF6);
  static const Color mint50 = Color(0xFFF2FBF5);
  static const Color mint55 = Color(0xFFF1FAF4);
  static const Color mint60 = Color(0xFFF1FBF5);
  static const Color mint70 = Color(0xFFEEFAF2);
  static const Color mint75 = Color(0xFFEFF8F2);
  static const Color mint80 = Color(0xFFEEF8F1);
  static const Color mint85 = Color(0xFFECF8F0);
  static const Color mint90 = Color(0xFFECF9F0);
  static const Color mint95 = Color(0xFFEDF8F1);
  static const Color mint100 = Color(0xFFE7F3ED);
  static const Color mint105 = Color(0xFFE7F2EC);
  static const Color mint110 = Color(0xFFE5F6EC);
  static const Color mint115 = Color(0xFFE4EBE6);
  static const Color mint120 = Color(0xFFE2F4E8);
  static const Color mint125 = Color(0xFFE2F4EA);
  static const Color mint150 = Color(0xFFDCEEE3);
  static const Color mint155 = Color(0xFFDCECE2);
  static const Color mint160 = Color(0xFFD9EDE0);
  static const Color mint165 = Color(0xFFD7EFE0);
  static const Color mint170 = Color(0xFFD7E7DD);
  static const Color mint175 = Color(0xFFD5F0DD);
  static const Color mint180 = Color(0xFFD3EEDC);
  static const Color mint185 = Color(0xFFD2F4DD);
  static const Color mint190 = Color(0xFFCFE9D8);
  static const Color mint195 = Color(0xFFC8E6D2);
  static const Color mint200 = Color(0xFFC7E6D1);
  static const Color mint205 = Color(0xFFC7E8D2);
  static const Color mint210 = Color(0xFFC6E8D1);
  static const Color mint215 = Color(0xFFC5E8D0);
  static const Color mint220 = Color(0xFFBFE6CB);
  static const Color mint225 = Color(0xFFBBE7C9);
  static const Color mint230 = Color(0xFFB9E8C8);
  static const Color mint235 = Color(0xFFB7E4C7);

  // ==========================================
  // 12. DEEP PETROL & COOL SLATE PALETTES
  // ==========================================
  static const Color petrol = Color(0xFF2B5B84);
  static const Color petrolDark = Color(0xFF36506B);
  static const Color petrolInk = Color(0xFF234B6E);
  static const Color petrolDarkInk = Color(0xFF293F54);
  static const Color petrolBg = Color(0xFFF2F6FA);
  static const Color petrolIconBg = Color(0xFFE2ECF5);
  static const Color petrolBorder = Color(0xFFC3D6E8);
  static const Color petrolTrack = Color(0xFFDCE7F2);
  static const Color petrolSlate = Color(0xFF315A8A);
  static const Color petrolCharcoal = Color(0xFF24303B);

  static const Color slate5 = Color(0xFFFAFBFD);
  static const Color slate10 = Color(0xFFFAFCFE);
  static const Color slate15 = Color(0xFFF9FBFD);
  static const Color slate20 = Color(0xFFF8FAFC);
  static const Color slate25 = Color(0xFFF7FAFC);
  static const Color slate30 = Color(0xFFF6F9FC);
  static const Color slate35 = Color(0xFFF4F7FA);
  static const Color slate40 = Color(0xFFF1F5F9);
  static const Color slate45 = Color(0xFFF1F4F8);
  static const Color slate50 = Color(0xFFEEF3F8);
  static const Color slate55 = Color(0xFFEEF2F6);
  static const Color slate60 = Color(0xFFEDF2F7);
  static const Color slate70 = Color(0xFFEAEEF4);
  static const Color slate75 = Color(0xFFEAEFF5);
  static const Color slate80 = Color(0xFFE9EEF4);
  static const Color slate85 = Color(0xFFE8EEF5);
  static const Color slate90 = Color(0xFFE8EEF4);
  static const Color slate95 = Color(0xFFE6ECF3);
  static const Color slate100 = Color(0xFFE6ECF2);
  static const Color slate105 = Color(0xFFE5ECF3);
  static const Color slate110 = Color(0xFFE5E9F0);
  static const Color slate115 = Color(0xFFE2E8F0);
  static const Color slate120 = Color(0xFFE2E7EF);
  static const Color slate130 = Color(0xFFDCE9F2);
  static const Color slate140 = Color(0xFFDCE4EE);
  static const Color slate145 = Color(0xFFDCE3EC);
  static const Color slate150 = Color(0xFFD5DDE7);
  static const Color slate155 = Color(0xFFD5DCE6);
  static const Color slate160 = Color(0xFFD3DBE6);
  static const Color slate165 = Color(0xFFD2DAE6);
  static const Color slate170 = Color(0xFFCBD6DF);
  static const Color slate175 = Color(0xFFCBD5E1);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate700 = Color(0xFF334155);

  // ==========================================
  // 13. EDITORIAL AMBER, GOLD & WARM SAND
  // ==========================================
  static const Color amber5 = Color(0xFFFFFDF8);
  static const Color amber10 = Color(0xFFFFFCF5);
  static const Color amber15 = Color(0xFFFFFAF0);
  static const Color amber20 = Color(0xFFFFFAEB);
  static const Color amber25 = Color(0xFFFFFBEB);
  static const Color amber30 = Color(0xFFFFF8EB);
  static const Color amber35 = Color(0xFFFFF8E6);
  static const Color amber40 = Color(0xFFFFF6E5);
  static const Color amber50 = Color(0xFFFFF3C4);
  static const Color amber60 = Color(0xFFFFF1DC);
  static const Color amber70 = Color(0xFFFEF0C7);
  static const Color amber80 = Color(0xFFFFECC8);
  static const Color amber90 = Color(0xFFFDE68A);
  static const Color amber100 = Color(0xFFFBE0AC);
  static const Color amber110 = Color(0xFFF8D69D);
  static const Color amber120 = Color(0xFFF5DEC0);
  static const Color amber130 = Color(0xFFF4DFB2);
  static const Color amber140 = Color(0xFFF3C669);
  static const Color amber400 = Color(0xFFFFCC01);
  static const Color amber500 = Color(0xFFE88B14);
  static const Color amber550 = Color(0xFFE28A00);
  static const Color amber600 = Color(0xFFCA8A04);
  static const Color amber700 = Color(0xFFB66A00);
  static const Color amber750 = Color(0xFFB45309);
  static const Color amber800 = Color(0xFF9A6700);
  static const Color amber820 = Color(0xFF9A5506);
  static const Color amber850 = Color(0xFF9A5500);
  static const Color amber880 = Color(0xFF955800);
  static const Color amber900 = Color(0xFF8A520F);
  static const Color amber920 = Color(0xFF85480D);
  static const Color amber950 = Color(0xFF78350F);
  static const Color amber980 = Color(0xFF5E3A03);
  static const Color terracotta600 = Color(0xFFB34B29);
  static const Color warmBrown = Color(0xFF5C403A);

  // ==========================================
  // 14. SKILL PILLARS, CEFR & BADGE ACCENTS
  // ==========================================
  static const Color blue25 = Color(0xFFF6FAFF);
  static const Color blue50 = Color(0xFFF0F6FF);
  static const Color blue60 = Color(0xFFEFF6FF);
  static const Color blue75 = Color(0xFFEEF5FF);
  static const Color blue100 = Color(0xFFE7F1FF);
  static const Color blue125 = Color(0xFFE0F2FE);
  static const Color blue150 = Color(0xFFDBE9FF);
  static const Color blue175 = Color(0xFFDCEAFE);
  static const Color blue200 = Color(0xFFD5E4FA);
  static const Color blue225 = Color(0xFFCFE2FE);
  static const Color blue250 = Color(0xFFC8DBFA);
  static const Color blue300 = Color(0xFFC3DBFF);
  static const Color blue500 = Color(0xFF3B82F6);
  static const Color blue600 = Color(0xFF1D5BD6);
  static const Color blue650 = Color(0xFF1D4ED8);
  static const Color blue700 = Color(0xFF1E4EA8);
  static const Color blue750 = Color(0xFF0369A1);
  static const Color blue900 = Color(0xFF1E3A8A);

  static const Color indigo25 = Color(0xFFEEF2FF);
  static const Color indigo600 = Color(0xFF4338CA);
  static const Color violet25 = Color(0xFFF9F7FF);
  static const Color violet50 = Color(0xFFF5F3FF);
  static const Color violet75 = Color(0xFFF5F2FF);
  static const Color violet100 = Color(0xFFEDE9FE);
  static const Color violet125 = Color(0xFFEEE9FF);
  static const Color violet150 = Color(0xFFF3E8FF);
  static const Color violet175 = Color(0xFFF2ECF8);
  static const Color violet250 = Color(0xFFD5CAFF);
  static const Color violet400 = Color(0xFF7C5CFA);
  static const Color violet500 = Color(0xFF70539A);
  static const Color violet600 = Color(0xFF5B3FD6);
  static const Color violet700 = Color(0xFF7E22CE);
  static const Color violet900 = Color(0xFF4C1D95);

  static const Color teal25 = Color(0xFFF5FFFD);
  static const Color teal50 = Color(0xFFF0FDFA);
  static const Color teal100 = Color(0xFFCCFBF1);
  static const Color teal200 = Color(0xFF99F6E4);
  static const Color teal500 = Color(0xFF14B8A6);
  static const Color teal700 = Color(0xFF0F766E);

  static const Color rose25 = Color(0xFFFFF7FB);
  static const Color rose50 = Color(0xFFFDF2F8);
  static const Color rose100 = Color(0xFFFCE7F3);
  static const Color rose200 = Color(0xFFFBCFE8);
  static const Color rose500 = Color(0xFFEC4899);
  static const Color rose700 = Color(0xFFBE185D);

  static const Color error5 = Color(0xFFFFFBFB);
  static const Color error10 = Color(0xFFFFEEEE);
  static const Color error15 = Color(0xFFFDF4F3);
  static const Color error20 = Color(0xFFFFECEA);
  static const Color error30 = Color(0xFFF4D5D7);
  static const Color error35 = Color(0xFFFCD0CC);
  static const Color error80 = Color(0xFFF34737);
  static const Color error150 = Color(0xFFDC2626);
  static const Color error180 = Color(0xFFDE1B0C);
  static const Color error220 = Color(0xFFB42318);
  static const Color error240 = Color(0xFFB3261E);
  static const Color error350 = Color(0xFF861C13);

  // ==========================================
  // 15. TRANSLUCENT SHADOW, GLASS & FADE STOPS
  // ==========================================
  static const Color grey25Alpha00 = Color(0x00F4F7FB);
  static const Color grey25Alpha80 = Color(0xCCF4F7FB);
  static const Color grey25Alpha86 = Color(0xDCF4F7FB);
  static const Color grey100Alpha00 = Color(0x00E4E9F0);
  static const Color grey100Alpha90 = Color(0xE6E4E9F0);
  static const Color grey900Alpha04 = Color(0x0A1A2029);
  static const Color grey900Alpha05 = Color(0x0D1A2029);
  static const Color grey900Alpha055 = Color(0x0E1A2029);
  static const Color grey900Alpha06 = Color(0x0F1A2029);
  static const Color grey900Alpha07 = Color(0x121A2029);
  static const Color grey900Alpha08 = Color(0x141A2029);
  static const Color grey900Alpha09 = Color(0x171A2029);
  static const Color grey900Alpha16 = Color(0x281A2029);
  static const Color grey900Alpha165 = Color(0x291A2029);

  static const Color primary50Alpha90 = Color(0xE6DCF1E0);
  static const Color primary500Alpha01 = Color(0x0359B070);
  static const Color primary500Alpha22 = Color(0x3859B070);
  static const Color primary500Alpha30 = Color(0x4D59B070);
  static const Color primary700Alpha12 = Color(0x1E1E713B);
  static const Color primary700Alpha14 = Color(0x241E713B);
  static const Color primary700Alpha28 = Color(0x471E713B);

  static const Color forestShadow00 = Color(0x000D2115);
  static const Color forestShadow16 = Color(0x290D2115);
  static const Color forestShadow18 = Color(0x2E0D2115);
  static const Color forestShadow22 = Color(0x380D2115);
  static const Color forestShadow40 = Color(0x660D2115);
  static const Color forestInk04 = Color(0x0A0C2215);
  static const Color forestInk05 = Color(0x0D0C2215);
  static const Color forestInk48 = Color(0x7A0C2215);
  static const Color forestCanopy18 = Color(0x2E091A10);
  static const Color forestCanopy24 = Color(0x3D091A10);
  static const Color forestCanopy32 = Color(0x52091A10);
  static const Color forestCanopy42 = Color(0x6B091A10);

  static const Color emeraldShadow05 = Color(0x0D132C1C);
  static const Color emeraldShadow06 = Color(0x0F132C1C);
  static const Color emeraldShadow07 = Color(0x12132C1C);
  static const Color emeraldShadow08 = Color(0x14132C1C);
  static const Color emeraldDeepShadow00 = Color(0x00102B19);
  static const Color emeraldDeepShadow16 = Color(0x28102B19);
  static const Color emeraldBannerShadow28 = Color(0x470A1C10);
  static const Color emeraldOverlay65 = Color(0xA614532D);
  static const Color emeraldOverlay90 = Color(0xE614532D);

  static const Color emeraldMist04 = Color(0x0A142A1C);
  static const Color emeraldMist10 = Color(0x1A183020);
  static const Color emeraldMist15 = Color(0x260D2A18);
  static const Color emeraldMist15Alt = Color(0x260D2B19);
  static const Color emeraldMist18 = Color(0x2E0D2616);
  static const Color emeraldMist20 = Color(0x33081E11);
  static const Color emeraldMist22 = Color(0x38082012);
  static const Color emeraldMist28 = Color(0x470F2A18);
  static const Color emeraldMist40 = Color(0x66122B1B);
  static const Color emeraldMist45 = Color(0x73122B1B);

  static const Color emeraldGlass24 = Color(0x3D133620);
  static const Color emeraldGlass27 = Color(0x45133620);
  static const Color emeraldGlass72 = Color(0xB8112D1B);
  static const Color emeraldGlass74 = Color(0xBD163821);
  static const Color emeraldGlass74Alt = Color(0xBD1B4B2E);
  static const Color emeraldGlass76 = Color(0xC21B4B2E);
  static const Color emeraldGlass94 = Color(0xF0265638);
  static const Color emeraldGlass95 = Color(0xF2215937);
  static const Color emeraldGlass96 = Color(0xF5215937);

  static const Color mintSurface92 = Color(0xEBF4F9F6);
  static const Color slateAlpha94 = Color(0xF0E8EEF4);
}
