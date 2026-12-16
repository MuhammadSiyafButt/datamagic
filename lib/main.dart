import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:datamagic_lite/firebase_options.dart';
import 'package:datamagic_lite/data/app_state.dart';
import 'package:datamagic_lite/data/auth_service.dart';
import 'package:datamagic_lite/data/preferences_service.dart';
import 'package:datamagic_lite/screens/login_screen.dart';
import 'package:datamagic_lite/screens/home_screen.dart';
import 'package:datamagic_lite/theme/app_style.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();
  runApp(
    AppProvider(
      auth: AuthService(),
      prefs: PreferencesService(prefs: prefs),
      child: const MyApp(),
    ),
  );
}

/// Root widget of the app.
///
/// Listens to Firebase Authentication state changes and shows either the
/// LoginScreen (when signed out) or the HomeScreen (when signed in).
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: kPrimaryColor,
          brightness: Brightness.light,
        ).copyWith(
          primary: kPrimaryColor,
          onSurface: kTextPrimaryColor,
          surface: kSurfaceColor,
          error: kErrorColor,
        );

    OutlineInputBorder inputBorder(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusControl),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return MaterialApp(
      title: 'DataMagic Lite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: kFontFamily,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: kBackgroundColor,
        splashFactory: InkSparkle.splashFactory,

        // iOS-style slide transition on every platform feels smoother.
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: kTextPrimaryColor,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
        ),

        cardTheme: CardThemeData(
          color: kSurfaceColor,
          elevation: 0,
          margin: EdgeInsets.zero,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadiusPanel),
            side: const BorderSide(color: kBorderColor),
          ),
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: kSurfaceColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          labelStyle: kCaptionStyle.copyWith(fontSize: 14),
          floatingLabelStyle: const TextStyle(
            fontFamily: kFontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: kPrimaryColor,
          ),
          hintStyle: kCaptionStyle.copyWith(
            fontSize: 14,
            color: kTextSecondaryColor.withValues(alpha: 0.7),
          ),
          prefixIconColor: kTextSecondaryColor,
          border: inputBorder(kBorderColor),
          enabledBorder: inputBorder(kBorderColor),
          focusedBorder: inputBorder(kPrimaryColor, 1.6),
          errorBorder: inputBorder(kErrorColor),
          focusedErrorBorder: inputBorder(kErrorColor, 1.6),
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: kPrimaryColor,
            foregroundColor: Colors.white,
            textStyle: kButtonStyle,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusControl),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
        ),

        dividerTheme: const DividerThemeData(
          color: kBorderColor,
          thickness: 1,
          space: 1,
        ),

        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: kInkColor,
          contentTextStyle: const TextStyle(
            fontFamily: kFontFamily,
            fontSize: 14,
            color: Colors.white,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadiusControl),
          ),
        ),
      ),
      // Auth gate: show the login screen while signing out, otherwise home.
      home: StreamBuilder<User?>(
        stream: AppProvider.of(context).auth.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasData && snapshot.data != null) {
            return const HomeScreen();
          }
          return const LoginScreen();
        },
      ),
    );
  }
}
