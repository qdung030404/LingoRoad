import 'package:flutter/material.dart';

class AppRadius {
  AppRadius._();

  static const double micro = 2.0;
  static const double r3 = 3.0;
  static const double r3_5 = 3.5;
  static const double xxs = 4.0;
  static const double r5 = 5.0;
  static const double xs = 6.0;
  static const double r7 = 7.0;
  static const double r8 = 8.0;
  static const double r9 = 9.0;
  static const double sm = 10.0;
  static const double r11 = 11.0;
  static const double r12 = 12.0;
  static const double r13 = 13.0;
  static const double md = 14.0;
  static const double r15 = 15.0;
  static const double r16 = 16.0;
  static const double r18 = 18.0;
  static const double lg = 20.0;
  static const double r22 = 22.0;
  static const double xl = 24.0;
  static const double r26 = 26.0;
  static const double xxl = 28.0;
  static const double r34 = 34.0;
  static const double r44 = 44.0;
  static const double r64 = 64.0;
  static const double r99 = 99.0;
  static const double full = 999.0;

  // Point (Radius) presets
  static const Radius microPoint = Radius.circular(micro);
  static const Radius xxsPoint = Radius.circular(xxs);
  static const Radius xsPoint = Radius.circular(xs);
  static const Radius tagPoint = Radius.circular(r8);
  static const Radius smPoint = Radius.circular(sm);
  static const Radius cardSmPoint = Radius.circular(r12);
  static const Radius mdPoint = Radius.circular(md);
  static const Radius sheetSmPoint = Radius.circular(r15);
  static const Radius cardPoint = Radius.circular(r16);
  static const Radius cardLgPoint = Radius.circular(r18);
  static const Radius lgPoint = Radius.circular(lg);
  static const Radius xlPoint = Radius.circular(xl);
  static const Radius sheetLgPoint = Radius.circular(r26);
  static const Radius xxlPoint = Radius.circular(xxl);
  static const Radius pillPoint = Radius.circular(r99);
  static const Radius fullPoint = Radius.circular(full);

  // Semantic Radius conforming to AGENTS.md
  static const BorderRadius microRadius = BorderRadius.all(
    Radius.circular(micro),
  );
  static const BorderRadius hairlineRadius = BorderRadius.all(
    Radius.circular(r3),
  );
  static const BorderRadius tinyRadius = BorderRadius.all(
    Radius.circular(r3_5),
  );
  static const BorderRadius xxsRadius = BorderRadius.all(Radius.circular(xxs));
  static const BorderRadius badgeSmRadius = BorderRadius.all(
    Radius.circular(r5),
  );
  static const BorderRadius xsRadius = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius chipSmRadius = BorderRadius.all(
    Radius.circular(r7),
  );
  static const BorderRadius tagRadius = BorderRadius.all(Radius.circular(8));
  static const BorderRadius controlSmRadius = BorderRadius.all(
    Radius.circular(r9),
  );
  static const BorderRadius smRadius = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius controlRadius = BorderRadius.all(
    Radius.circular(r11),
  );
  static const BorderRadius cardSm = BorderRadius.all(Radius.circular(12));
  static const BorderRadius cardCompactRadius = BorderRadius.all(
    Radius.circular(r13),
  );
  static const BorderRadius mdRadius = BorderRadius.all(Radius.circular(md));
  static const BorderRadius sheetSmRadius = BorderRadius.all(
    Radius.circular(r15),
  );
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(16));
  static const BorderRadius cardMd = cardRadius;
  static const BorderRadius cardLgRadius = BorderRadius.all(
    Radius.circular(r18),
  );
  static const BorderRadius lgRadius = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius sheetMdRadius = BorderRadius.all(
    Radius.circular(r22),
  );
  static const BorderRadius dialogRadius = BorderRadius.all(
    Radius.circular(xl),
  );
  static const BorderRadius xlRadius = dialogRadius;
  static const BorderRadius xxlRadius = BorderRadius.all(
    Radius.circular(xxl),
  );
  static const BorderRadius heroRadius = BorderRadius.all(
    Radius.circular(r34),
  );
  static const BorderRadius orbSmRadius = BorderRadius.all(
    Radius.circular(r44),
  );
  static const BorderRadius orbRadius = BorderRadius.all(
    Radius.circular(r64),
  );
  static const BorderRadius buttonRadius = BorderRadius.all(
    Radius.circular(99),
  );
  static const BorderRadius inputRadius = BorderRadius.all(Radius.circular(99));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(full));

  // Vertical sheet presets
  static const BorderRadius topSm = BorderRadius.vertical(top: smPoint);
  static const BorderRadius topCardSm = BorderRadius.vertical(top: cardSmPoint);
  static const BorderRadius topMd = BorderRadius.vertical(top: mdPoint);
  static const BorderRadius topCard = BorderRadius.vertical(top: cardPoint);
  static const BorderRadius topCardLg = BorderRadius.vertical(top: cardLgPoint);
  static const BorderRadius topLg = BorderRadius.vertical(top: lgPoint);
  static const BorderRadius topXl = BorderRadius.vertical(top: xlPoint);
  static const BorderRadius topSheetLg = BorderRadius.vertical(
    top: sheetLgPoint,
  );
  static const BorderRadius bottomSheetRadius = BorderRadius.vertical(
    top: Radius.circular(xxl),
  );

  // Dynamic helpers for computed radii
  static BorderRadius all(double radius) =>
      BorderRadius.all(Radius.circular(radius));

  static Radius point(double radius) => Radius.circular(radius);

  static BorderRadius top(double radius) =>
      BorderRadius.vertical(top: Radius.circular(radius));

  static BorderRadius bottom(double radius) =>
      BorderRadius.vertical(bottom: Radius.circular(radius));

  // Aliases for backward compatibility
  static BorderRadius get button => buttonRadius;
  static BorderRadius get input => inputRadius;
  static BorderRadius get card => cardRadius;
  static BorderRadius get dialog => dialogRadius;
  static BorderRadius get bottomSheet => bottomSheetRadius;
}
