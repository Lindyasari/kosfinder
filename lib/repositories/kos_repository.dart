import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';

/// Kontrak akses data kos dari sumber backend.
abstract class KosRepository {
  /// Mengambil daftar kos publik awal diurutkan dari yang terbaru.
  Future<List<Kos>> fetchKosList();
}

/// Implementasi [KosRepository] menggunakan Supabase PostgREST.
class SupabaseKosRepository implements KosRepository {
  SupabaseKosRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

  @override
  Future<List<Kos>> fetchKosList() async {
    final response = await _supabase
        .from('kos')
        .select()
        .order('created_at', ascending: false);

    return response
        .map<Kos>((row) => Kos.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }
}
