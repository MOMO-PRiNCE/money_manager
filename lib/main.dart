import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/category.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize (
    url:'https://qegmishkxzdlnhbjikpk.supabase.co',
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
      home: RealSupabaseTestScreen(),
    );
  }
}
class RealSupabaseTestScreen extends StatelessWidget {
  const RealSupabaseTestScreen({super.key});
  Future<Category> fetchTestCategory() async {
    final response = await Supabase.instance.client
    .from('categories')
    .select()
    .eq('id',1)
    .single();
    return Category.fromjson(response);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: FutureBuilder<Category>(
        future: fetchTestCategory(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Erreur de connexion:\n${snapshot.error}',
                  style: TextStyle(color: Colors.red, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ) ,
            );
          }
          final laVraieCategorie = snapshot.data!;
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 70),
                const SizedBox(height: 15),
                const Text(
                  'Connexion Supabase Reussie !',
                  style: TextStyle(color: Colors.green,fontSize:22, fontWeight:FontWeight.bold)
                ),
                const SizedBox(height: 30),
                const Text('Donnee recuperee en direct:', style:TextStyle(color: Colors.grey)),
                const SizedBox(height: 5),
                Text('Nom: ${laVraieCategorie.name}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text('Icone:${laVraieCategorie.icon}',style: const TextStyle(fontSize: 18, color: Colors.teal)),
                Text('Type:${laVraieCategorie.type}',style: const TextStyle(fontSize: 16)),
              ],
            ),
          );
        },
      ),
    );
  }
}