import 'package:flutter/foundation.dart';
import '../../domain/entities/saved_route_entity.dart';
import '../../domain/repositories/saved_route_repository.dart';

class SavedRouteProvider extends ChangeNotifier {
  final SavedRouteRepository _repository;

  SavedRouteProvider(this._repository);

  List<SavedRouteEntity> _routes = [];
  bool _isLoading = false;
  String? _error;

  List<SavedRouteEntity> get routes => _routes;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isEmpty => !_isLoading && _routes.isEmpty && _error == null;

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _routes = await _repository.getSavedRoutes();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Taslağı backend'e kaydeder; dönen (id + routeImageUrl'lü) kayıt listeye
  /// eklenir ve döndürülür. Hata fırlatabilir — çağıran gösterir.
  Future<SavedRouteEntity> save(SavedRouteEntity draft) async {
    final saved = await _repository.saveRoute(draft);
    _routes = [saved, ..._routes.where((r) => r.id != saved.id)];
    notifyListeners();
    return saved;
  }

  /// GPX'ten içe aktarılan taslağı kaydeder (Plus — sunucu doğrular).
  /// [save] ile aynı şekilde listeyi günceller.
  Future<SavedRouteEntity> importFromGpx(SavedRouteEntity draft) async {
    final saved = await _repository.importFromGpx(draft);
    _routes = [saved, ..._routes.where((r) => r.id != saved.id)];
    notifyListeners();
    return saved;
  }

  Future<void> delete(int id) async {
    await _repository.deleteRoute(id);
    _routes = _routes.where((r) => r.id != id).toList();
    notifyListeners();
  }

  /// Logout'ta çağrılır — önceki kullanıcının rotaları bellekte kalmasın.
  void clear() {
    _routes = [];
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}
