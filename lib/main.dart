import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future <void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // await Supabase.initialize(
    // url: 'VOTRE_URL_SUPABASE',
    // anonKey: 'VOTRE_CLE_ANON_SUPABASE',
  // );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Money_Manager',
   home: Scaffold(
      body: Center(
        child: Text(
          'hello world',
          style: TextStyle(fontSize:24,fontWeight:FontWeight.bold),
        ),
      ),
    ),
   );
  } 
}