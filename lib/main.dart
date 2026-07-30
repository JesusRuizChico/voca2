import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:vocacional2/pages/auth/inicio.dart';
import 'providers/auth_provider.dart';
import 'package:vocacional2/pages/auth/login_page.dart';
import 'package:vocacional2/pages/auth/register_page.dart';
import 'package:vocacional2/pages/student/home_page.dart';
import 'package:vocacional2/pages/admin/admin_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  
  if (kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS) {
    await Firebase.initializeApp();
  } else {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyBMz5yhqPIAr_8Tahb8BMCCar9KSksZc54",
        appId: "1:223248033350:web:de8e921ebf9c17ff7e8c47",
        messagingSenderId: "223248033350",
        projectId: "vocacional2-66d2c",
        storageBucket: "vocacional2-66d2c.firebasestorage.app",
        authDomain: "vocacional2-66d2c.firebaseapp.com",
      ),
    );
  }

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Flutter Demo',
        theme: ThemeData(
          primarySwatch: Colors.blue,
        ),
        initialRoute: '/inicio',
        routes: {
          '/inicio': (context) => PantallaInicio(),
          '/login': (context) => LoginPage(),
          '/register': (context) => RegisterPage(),
          '/home': (context) => HomePage(),
          '/admin': (context) => AdminPage(),
        },
      ),
    );
  }
}
