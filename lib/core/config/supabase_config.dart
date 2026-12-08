import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static Future<void> initialize() async {
    await dotenv.load(fileName: '.env');

    final url = dotenv.env['SUPABASE_URL']?.trim() ?? '';
    final publishableKey =
        (dotenv.env['SUPABASE_PUBLISHABLE_KEY'] ??
                dotenv.env['SUPABASE_ANON_KEY'] ??
                '')
            .trim();

    if (url.isEmpty || publishableKey.isEmpty) {
      throw StateError(
        'Faltan SUPABASE_URL o la llave pública en el archivo .env',
      );
    }

    await Supabase.initialize(url: url, publishableKey: publishableKey);
  }
}

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});
