import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/auth/login_screen.dart';
void main() async {
   WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qegmishkxzdlnhbjikpk.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFlZ21pc2hreHpkbG5oYmppa3BrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODM1ODIyMDUsImV4cCI6MjA5OTE1ODIwNX0.sVUUQ9FD5M-EYWkvZgp5bEBM5JuDHcVgmCVw_pBIdZM',
  );

  runApp(const MyApp());
}
class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
     debugShowCheckedModeBanner: false,
      home: LoginScreen(),
    );
  }
}