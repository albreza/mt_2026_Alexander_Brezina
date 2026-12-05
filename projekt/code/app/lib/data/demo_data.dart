import 'package:flutter/foundation.dart';

/// Data for the December 8 navigation checkpoint.
/// No server requests are made and all changes are intentionally temporary.
class StoreInfo {
  StoreInfo(this.id, this.name, this.address);
  final String id;
  final String name;
  final String address;
}

class StockBatch {
  StockBatch({required this.id, required this.storeId, required this.product,
    required this.lot, required this.zone, required this.count,
    required this.expiry, required this.dateType, this.status = 'Na sklade'});
  final String id;
  final String storeId;
  String product;
  String lot;
  String zone;
  int count;
  DateTime expiry;
  String dateType;
  String status;
}

class WorkTask {
  WorkTask({required this.id, required this.storeId, required this.title,
    required this.zone, required this.assignee, this.done = false});
  final String id;
  final String storeId;
  final String title;
  final String zone;
  final String assignee;
  bool done;
}

class StoreLayout {
  StoreLayout({required this.id, required this.storeId,
    required this.title, required this.zones});
  final String id;
  final String storeId;
  String title;
  final List<String> zones;
}

class StaffMember {
  StaffMember({required this.id, required this.storeId, required this.name,
    required this.role, this.pending = false});
  final String id;
  final String storeId;
  final String name;
  String role;
  bool pending;
}

class DemoStore extends ChangeNotifier {
  DemoStore() {
    final now = DateTime.now();
    stores.addAll([
      StoreInfo('trnava', 'Trnava – Centrum', 'Hlavná 12, Trnava'),
      StoreInfo('bratislava', 'Bratislava – Ružinov', 'Ružinovská 24, Bratislava'),
    ]);
    batches.addAll([
      StockBatch(id: 'b1', storeId: 'trnava', product: 'Mlieko 1 l', lot: 'ML-2412', zone: 'Chladené', count: 18, expiry: now.add(const Duration(days: 2)), dateType: 'Spotrebujte do'),
      StockBatch(id: 'b2', storeId: 'trnava', product: 'Biely jogurt 150 g', lot: 'JG-108', zone: 'Chladené', count: 24, expiry: now.add(const Duration(days: 5)), dateType: 'Spotrebujte do'),
      StockBatch(id: 'b3', storeId: 'trnava', product: 'Ryža 1 kg', lot: 'RZ-009', zone: 'Trvanlivé', count: 43, expiry: now.add(const Duration(days: 110)), dateType: 'Min. trvanlivosť'),
      StockBatch(id: 'b4', storeId: 'trnava', product: 'Banány', lot: 'BN-502', zone: 'Ovocie a zelenina', count: 36, expiry: now.add(const Duration(days: 1)), dateType: 'Kontrola kvality'),
      StockBatch(id: 'b5', storeId: 'bratislava', product: 'Šunka 100 g', lot: 'SK-801', zone: 'Chladené', count: 12, expiry: now.add(const Duration(days: 2)), dateType: 'Spotrebujte do'),
      StockBatch(id: 'b6', storeId: 'bratislava', product: 'Cestoviny 500 g', lot: 'CT-012', zone: 'Trvanlivé', count: 55, expiry: now.add(const Duration(days: 200)), dateType: 'Min. trvanlivosť'),
    ]);
    tasks.addAll([
      WorkTask(id: 't1', storeId: 'trnava', title: 'Skontrolovať mliečne výrobky', zone: 'Chladené', assignee: 'Martin'),
      WorkTask(id: 't2', storeId: 'trnava', title: 'Doplniť banány v regáli', zone: 'Ovocie a zelenina', assignee: 'Lucia'),
      WorkTask(id: 't3', storeId: 'trnava', title: 'Preveriť regál s ryžou', zone: 'Trvanlivé', assignee: 'Martin', done: true),
      WorkTask(id: 't4', storeId: 'bratislava', title: 'Skontrolovať šunku', zone: 'Chladené', assignee: 'Eva'),
    ]);
    layouts.addAll([
      StoreLayout(id: 'l1', storeId: 'trnava', title: 'Hlavná predajná plocha', zones: ['Vstup', 'Ovocie a zelenina', 'Pečivo', 'Chladené', 'Trvanlivé', 'Pokladne']),
      StoreLayout(id: 'l2', storeId: 'trnava', title: 'Zázemie a sklad', zones: ['Príjem tovaru', 'Suchý sklad', 'Chladiareň', 'Zamestnanci']),
      StoreLayout(id: 'l3', storeId: 'bratislava', title: 'Predajňa Ružinov', zones: ['Vstup', 'Chladené', 'Trvanlivé', 'Ovocie', 'Pokladne']),
    ]);
    members.addAll([
      StaffMember(id: 'm1', storeId: 'trnava', name: 'Alex – vedúci', role: 'Vedúci'),
      StaffMember(id: 'm2', storeId: 'trnava', name: 'Martin Novák', role: 'Zamestnanec'),
      StaffMember(id: 'm3', storeId: 'trnava', name: 'Lucia Kováčová', role: 'Zamestnanec'),
      StaffMember(id: 'm4', storeId: 'trnava', name: 'Petra Malá', role: 'Zamestnanec', pending: true),
      StaffMember(id: 'm5', storeId: 'bratislava', name: 'Eva Horváthová', role: 'Vedúci'),
      StaffMember(id: 'm6', storeId: 'bratislava', name: 'Tomáš Bielik', role: 'Zamestnanec'),
    ]);
    events.addAll(['Ukážkové dáta boli načítané', 'Trnava – Centrum: posledná kontrola dnes', 'Ružinov: úloha na kontrolu šunky']);
  }

  final List<StoreInfo> stores = [];
  final List<StockBatch> batches = [];
  final List<WorkTask> tasks = [];
  final List<StoreLayout> layouts = [];
  final List<StaffMember> members = [];
  final List<String> events = [];
  String activeStoreId = 'trnava';
  bool manager = true;
  int _nextId = 100;

  StoreInfo get activeStore => stores.firstWhere((s) => s.id == activeStoreId);
  List<StockBatch> get stock => batches.where((b) => b.storeId == activeStoreId).toList();
  List<WorkTask> get work => tasks.where((t) => t.storeId == activeStoreId).toList();
  List<StoreLayout> get plans => layouts.where((l) => l.storeId == activeStoreId).toList();
  List<StaffMember> get team => members.where((m) => m.storeId == activeStoreId).toList();
  List<StockBatch> get urgent => stock.where((b) => b.status != 'Vyradené' && b.expiry.difference(DateTime.now()).inDays < 4).toList();

  void selectStore(String id) { activeStoreId = id; notifyListeners(); }
  void toggleRole(bool value) { manager = value; notifyListeners(); }
  void createStore(String name) {
    final id = 'store${_nextId++}';
    stores.add(StoreInfo(id, name, 'Ukážková predajňa'));
    layouts.add(StoreLayout(id: 'layout${_nextId++}', storeId: id, title: 'Základná plocha', zones: ['Vstup', 'Regály', 'Pokladňa']));
    events.insert(0, 'Vytvorená ukážková predajňa: $name');
    notifyListeners();
  }
  void saveBatch({StockBatch? editing, required String product, required String lot,
    required String zone, required int count, required DateTime expiry, required String dateType}) {
    if (editing == null) {
      batches.add(StockBatch(id: 'batch${_nextId++}', storeId: activeStoreId,
        product: product, lot: lot, zone: zone, count: count,
        expiry: expiry, dateType: dateType));
      events.insert(0, 'Pridaná dávka: $product');
    } else {
      editing.product = product; editing.lot = lot; editing.zone = zone;
      editing.count = count; editing.expiry = expiry; editing.dateType = dateType;
      events.insert(0, 'Upravená dávka: $product');
    }
    notifyListeners();
  }
  void setBatchStatus(StockBatch batch, String status) {
    batch.status = status;
    events.insert(0, '${batch.product}: stav $status'); notifyListeners();
  }
  void addTask(String title, String zone, String assignee) {
    tasks.add(WorkTask(id: 'task${_nextId++}', storeId: activeStoreId,
      title: title, zone: zone, assignee: assignee));
    events.insert(0, 'Vytvorená úloha: $title'); notifyListeners();
  }
  void toggleTask(WorkTask task, bool done) {
    task.done = done;
    events.insert(0, '${done ? 'Splnená' : 'Obnovená'} úloha: ${task.title}'); notifyListeners();
  }
  void addLayout(String name) {
    layouts.add(StoreLayout(id: 'layout${_nextId++}', storeId: activeStoreId,
      title: name, zones: ['Vstup', 'Regál A', 'Regál B', 'Pokladňa']));
    events.insert(0, 'Pridaný plán: $name'); notifyListeners();
  }
  void approve(StaffMember member) {
    member.pending = false; events.insert(0, 'Schválený prístup: ${member.name}'); notifyListeners();
  }
}

String shortDate(DateTime date) => '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

int daysLeft(DateTime date) {
  final today = DateTime.now();
  final a = DateTime(today.year, today.month, today.day);
  final b = DateTime(date.year, date.month, date.day);
  return b.difference(a).inDays;
}
