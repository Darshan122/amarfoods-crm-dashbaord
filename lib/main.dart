import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'providers/buyer_provider.dart';
import 'utils/crm_theme.dart';
import 'views/dashboard_view.dart';

import 'services/template_service.dart';

class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization warning: $e');
  }
  runApp(const BuyerCRMApp());
}

class BuyerCRMApp extends StatefulWidget {
  const BuyerCRMApp({super.key});

  @override
  State<BuyerCRMApp> createState() => _BuyerCRMAppState();
}

class _BuyerCRMAppState extends State<BuyerCRMApp> {
  late final BuyerProvider _buyerProvider;

  @override
  void initState() {
    super.initState();
    _buyerProvider = BuyerProvider();
    TemplateService().init();
  }

  @override
  void dispose() {
    _buyerProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _buyerProvider,
      builder: (context, _) {
        return MaterialApp(
          title: 'Amar Foods - B2B Sales & Importer CRM',
          debugShowCheckedModeBanner: false,
          scrollBehavior: AppScrollBehavior(),
          theme: ThemeData.light().copyWith(
            scaffoldBackgroundColor: CrmColors.canvas,
            colorScheme: const ColorScheme.light(
              primary: CrmColors.brandPlum, // Logo "Amar" Onion Plum
              secondary: CrmColors.brandGreen, // Logo "FOODS" Green
              tertiary: CrmColors.internationalBlue,
              surface: CrmColors.surface,
              outline: CrmColors.border,
            ),
            textTheme: GoogleFonts.outfitTextTheme(ThemeData.light().textTheme),
            progressIndicatorTheme: const ProgressIndicatorThemeData(
              color: CrmColors.brandPlum,
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: CrmColors.brandPlum,
                foregroundColor: Colors.white,
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: CrmColors.brandPlum),
            ),
            inputDecorationTheme: InputDecorationTheme(
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: CrmColors.brandPlum,
                  width: 1.6,
                ),
              ),
              floatingLabelStyle: const TextStyle(color: CrmColors.brandPlum),
            ),
            chipTheme: ChipThemeData(
              selectedColor: CrmColors.brandPlumTint,
              checkmarkColor: CrmColors.brandPlumDark,
              side: const BorderSide(color: CrmColors.border),
              labelStyle: const TextStyle(color: CrmColors.textPrimary),
            ),
            segmentedButtonTheme: SegmentedButtonThemeData(
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return CrmColors.brandPlumTint.withValues(alpha: 0.7);
                  }
                  return Colors.white;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return CrmColors.brandPlumDark;
                  }
                  return CrmColors.textSecondary;
                }),
              ),
            ),
          ),
          home: DashboardView(provider: _buyerProvider),
        );
      },
    );
  }
}
