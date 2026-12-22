import '../update_record.dart';

/// `update.json` (FT-115, FT-135).
abstract interface class UpdateStore {
  /// Fichier absent ou illisible : [UpdateRecord] vide.
  Future<UpdateRecord> load();

  Future<void> save(UpdateRecord record);
}
