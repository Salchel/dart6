import '../models/medicine.dart';

class Repository {
  final Map<int, Medicine> _items = {};

  void add(Medicine item) {
    _items[item.id] = item;
  }

  void remove(int id) {
    _items.remove(id);
  }

  void update(Medicine item) {
    _items[item.id] = item;
  }

  Medicine? getById(int id) {
    return _items[id];
  }

  List<Medicine> getAll() {
    return _items.values.toList();
  }

  void clearAndLoad(List<Medicine> newItems) {
    _items.clear();
    for (var item in newItems) {
      _items[item.id] = item;
    }
  }
}