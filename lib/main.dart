import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart';

const Color brand = Color(0xFF147D64);
final money = NumberFormat('#,##0.##', 'en_US');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDb.instance.init();
  runApp(const MaktabApp());
}

class AppDb {
  AppDb._();
  static final instance = AppDb._();
  late Database db;

  Future<void> init() async {
    final path = p.join(await getDatabasesPath(), 'maktab_alsudair.db');
    db = await openDatabase(path, version: 1, onCreate: (d, v) async {
      await d.execute('CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, price REAL NOT NULL, qty INTEGER NOT NULL)');
      await d.execute('CREATE TABLE sales(id INTEGER PRIMARY KEY AUTOINCREMENT, product TEXT, qty INTEGER, total REAL, paid REAL, customer TEXT, created TEXT)');
      await d.execute('CREATE TABLE debts(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, amount REAL, paid REAL, created TEXT)');
      await d.execute('CREATE TABLE incomes(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, amount REAL, created TEXT)');
    });
  }

  Future<List<Map<String, Object?>>> all(String table) =>
      db.query(table, orderBy: 'id DESC');
}

class MaktabApp extends StatelessWidget {
  const MaktabApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'مكتب السدير',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: brand, brightness: Brightness.light),
      scaffoldBackgroundColor: const Color(0xFFF5F7F6),
      appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Color(0xFF18332C), centerTitle: true),
      cardTheme: CardThemeData(color: Colors.white, elevation: 1, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    ),
    home: const Directionality(textDirection: TextDirection.rtl, child: HomePage()),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  void refresh() => setState(() {});
  @override
  Widget build(BuildContext context) {
    final pages = [
      Dashboard(onRefresh: refresh),
      ProductsPage(onRefresh: refresh),
      SalesPage(onRefresh: refresh),
      DebtsPage(onRefresh: refresh),
      IncomesPage(onRefresh: refresh),
    ];
    const titles = ['الرئيسية', 'المنتجات والمخزون', 'المبيعات', 'الديون', 'الواردات'];
    return Scaffold(
      appBar: AppBar(title: Text(titles[tab]), actions: [IconButton(onPressed: refresh, icon: const Icon(Icons.refresh))]),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'المنتجات'),
          NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'المبيعات'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: 'الديون'),
          NavigationDestination(icon: Icon(Icons.payments_outlined), label: 'الواردات'),
        ],
      ),
    );
  }
}

class Dashboard extends StatelessWidget {
  final VoidCallback onRefresh;
  const Dashboard({super.key, required this.onRefresh});
  Future<double> total(String table, String column) async {
    final r = await AppDb.instance.db.rawQuery('SELECT COALESCE(SUM($column),0) AS v FROM $table');
    return (r.first['v'] as num).toDouble();
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<double>>(
    future: Future.wait([total('sales','total'), total('debts','amount'), total('incomes','amount')]),
    builder: (context, s) {
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final labels = ['إجمالي المبيعات', 'إجمالي الديون', 'إجمالي الواردات'];
      final icons = [Icons.trending_up, Icons.account_balance_wallet, Icons.payments];
      return ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: brand, borderRadius: BorderRadius.circular(20)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مرحباً بك في', style: TextStyle(color: Colors.white70)),
            SizedBox(height: 6), Text('مكتب السدير', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold)),
            SizedBox(height: 6), Text('نظام إدارة المبيعات والمخزون', style: TextStyle(color: Colors.white70)),
          ])),
        const SizedBox(height: 14),
        for (var i=0; i<3; i++) Card(child: ListTile(
          leading: CircleAvatar(backgroundColor: brand.withValues(alpha: .1), child: Icon(icons[i], color: brand)),
          title: Text(labels[i]), subtitle: Text('${money.format(s.data![i])} د.ع'),
        )),
        const SizedBox(height: 12),
        const Text('ابدأ من الشريط السفلي لإدارة المنتجات والمبيعات والديون والواردات.'),
      ]);
    },
  );
}

class ProductsPage extends StatefulWidget {
  final VoidCallback onRefresh;
  const ProductsPage({super.key, required this.onRefresh});
  @override
  State<ProductsPage> createState() => _ProductsPageState();
}
class _ProductsPageState extends State<ProductsPage> {
  Future<void> add() async {
    final name = TextEditingController(), price = TextEditingController(), qty = TextEditingController(text: '0');
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('إضافة منتج'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        field(name, 'اسم المنتج'), field(price, 'السعر بالدينار', numeric: true), field(qty, 'الكمية', numeric: true),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ'))],
    ));
    if (ok != true) return;
    final pr = double.tryParse(price.text), q = int.tryParse(qty.text);
    if (name.text.trim().isEmpty || pr == null || pr < 0 || q == null || q < 0) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تحقق من البيانات المدخلة')));
      return;
    }
    await AppDb.instance.db.insert('products', {'name': name.text.trim(), 'price': pr, 'qty': q});
    setState(() {}); widget.onRefresh();
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String,Object?>>>(
    future: AppDb.instance.all('products'),
    builder: (c,s) {
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final rows = s.data!;
      return Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: Row(children: [
          Expanded(child: Text('عدد المنتجات: ${rows.length}')),
          FilledButton.icon(onPressed: add, icon: const Icon(Icons.add), label: const Text('إضافة')),
        ])),
        Expanded(child: rows.isEmpty ? const Center(child: Text('لا توجد منتجات بعد')) : ListView.builder(
          itemCount: rows.length, itemBuilder: (c,i) {
            final r = rows[i];
            return Card(child: ListTile(
              leading: const Icon(Icons.inventory_2, color: brand),
              title: Text('${r['name']}'),
              subtitle: Text('السعر: ${money.format(r['price'])} د.ع'),
              trailing: Text('الكمية: ${r['qty']}'),
            ));
          },
        )),
      ]);
    },
  );
}

class SalesPage extends StatefulWidget {
  final VoidCallback onRefresh;
  const SalesPage({super.key, required this.onRefresh});
  @override
  State<SalesPage> createState() => _SalesPageState();
}
class _SalesPageState extends State<SalesPage> {
  Future<void> add() async {
    final products = await AppDb.instance.all('products');
    if (!mounted) return;
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أضف منتجات أولاً')));
      return;
    }
    int? selected = products.first['id'] as int;
    final qty = TextEditingController(text: '1');
    final paid = TextEditingController();
    final customer = TextEditingController();
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
      title: const Text('تسجيل عملية بيع'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<int>(
          value: selected,
          decoration: const InputDecoration(labelText: 'المنتج'),
          items: products.map((e) => DropdownMenuItem<int>(
            value: e['id'] as int,
            child: Text('${e['name']} (متوفر ${e['qty']})'),
          )).toList(),
          onChanged: (v) => setDialog(() => selected = v),
        ),
        field(qty, 'الكمية', numeric: true),
        field(customer, 'اسم الزبون (اختياري)'),
        field(paid, 'المبلغ المستلم (اتركه فارغاً للدفع الكامل)', numeric: true),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(onPressed: () async {
          try {
            final product = products.firstWhere((e) => e['id'] == selected);
            final q = int.parse(qty.text);
            final available = product['qty'] as int;
            final price = (product['price'] as num).toDouble();
            final total = q * price;
            final payment = paid.text.trim().isEmpty ? total : double.parse(paid.text);
            if (q < 1 || q > available || payment < 0 || payment > total) throw Exception('تحقق من الكمية والمبلغ');
            final now = DateTime.now().toString().substring(0,16);
            await AppDb.instance.db.transaction((t) async {
              await t.update('products', {'qty': available-q}, where: 'id=?', whereArgs: [selected]);
              await t.insert('sales', {'product': product['name'], 'qty': q, 'total': total, 'paid': payment, 'customer': customer.text, 'created': now});
              if (payment < total) {
                await t.insert('debts', {'name': customer.text.trim().isEmpty ? 'زبون غير مسمى' : customer.text.trim(), 'amount': total-payment, 'paid': 0, 'created': now});
              }
            });
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) setState(() {});
            widget.onRefresh();
          } catch (e) {
            if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e')));
          }
        }, child: const Text('تأكيد البيع')),
      ],
    )));
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String,Object?>>>(
    future: AppDb.instance.all('sales'),
    builder: (c,s) {
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final rows = s.data!;
      return Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: Row(children: [
          Expanded(child: Text('عمليات البيع: ${rows.length}')),
          FilledButton.icon(onPressed: add, icon: const Icon(Icons.add), label: const Text('بيع جديد')),
        ])),
        Expanded(child: rows.isEmpty ? const Center(child: Text('لا توجد عمليات بيع')) : ListView.builder(
          itemCount: rows.length, itemBuilder: (c,i) {
            final r = rows[i];
            return Card(child: ListTile(
              leading: const Icon(Icons.receipt_long, color: brand),
              title: Text('${r['product']} × ${r['qty']}'),
              subtitle: Text('${r['created']} • المستلم ${money.format(r['paid'])} د.ع'),
              trailing: Text('${money.format(r['total'])} د.ع'),
            ));
          },
        )),
      ]);
    },
  );
}

class DebtsPage extends StatefulWidget {
  final VoidCallback onRefresh;
  const DebtsPage({super.key, required this.onRefresh});
  @override
  State<DebtsPage> createState() => _DebtsPageState();
}
class _DebtsPageState extends State<DebtsPage> {
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String,Object?>>>(
    future: AppDb.instance.all('debts'),
    builder: (c,s) {
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final rows = s.data!;
      return rows.isEmpty ? const Center(child: Text('لا توجد ديون مسجلة')) : ListView.builder(
        itemCount: rows.length, itemBuilder: (c,i) {
          final r = rows[i];
          final remaining = (r['amount'] as num).toDouble() - (r['paid'] as num).toDouble();
          return Card(child: ListTile(
            leading: const Icon(Icons.account_balance_wallet, color: brand),
            title: Text('${r['name']}'),
            subtitle: Text('${r['created']}'),
            trailing: Text('${money.format(remaining)} د.ع'),
          ));
        },
      );
    },
  );
}

class IncomesPage extends StatefulWidget {
  final VoidCallback onRefresh;
  const IncomesPage({super.key, required this.onRefresh});
  @override
  State<IncomesPage> createState() => _IncomesPageState();
}
class _IncomesPageState extends State<IncomesPage> {
  Future<void> add() async {
    final title = TextEditingController(), amount = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('تسجيل وارد / إيراد'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [field(title,'بيان الوارد'), field(amount,'المبلغ بالدينار',numeric:true)]),
      actions: [TextButton(onPressed: () => Navigator.pop(c,false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(c,true), child: const Text('حفظ'))],
    ));
    if (ok != true) return;
    final value = double.tryParse(amount.text);
    if (title.text.trim().isEmpty || value == null || value <= 0) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أدخل البيان والمبلغ بشكل صحيح')));
      return;
    }
    await AppDb.instance.db.insert('incomes', {'title': title.text.trim(), 'amount': value, 'created': DateTime.now().toString().substring(0,16)});
    setState(() {}); widget.onRefresh();
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String,Object?>>>(
    future: AppDb.instance.all('incomes'),
    builder: (c,s) {
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final rows = s.data!;
      return Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: Row(children: [
          Expanded(child: Text('الواردات: ${rows.length}')),
          FilledButton.icon(onPressed: add, icon: const Icon(Icons.add), label: const Text('إضافة وارد')),
        ])),
        Expanded(child: rows.isEmpty ? const Center(child: Text('لا توجد واردات مسجلة')) : ListView.builder(
          itemCount: rows.length, itemBuilder: (c,i) {
            final r = rows[i];
            return Card(child: ListTile(
              leading: const Icon(Icons.payments, color: brand),
              title: Text('${r['title']}'),
              subtitle: Text('${r['created']}'),
              trailing: Text('${money.format(r['amount'])} د.ع'),
            ));
          },
        )),
      ]);
    },
  );
}

Widget field(TextEditingController c, String label, {bool numeric = false}) => Padding(
  padding: const EdgeInsets.only(top: 8),
  child: TextField(
    controller: c,
    keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
    decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
  ),
);
