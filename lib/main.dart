import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

void main() => runApp(const GanjinehApp());

const navy = Color(0xFF101B3A);
const blue = Color(0xFF536DFE);
const page = Color(0xFFF4F6FB);

class Txn {
  Txn(this.title, this.amount, this.income, this.category, this.date);
  final String title, category, date;
  final int amount;
  final bool income;
  Map<String, dynamic> toJson() => {'title': title, 'amount': amount, 'income': income, 'category': category, 'date': date};
  factory Txn.fromJson(Map<String, dynamic> j) => Txn(j['title'] ?? '', j['amount'] ?? 0, j['income'] ?? true, j['category'] ?? 'عمومی', j['date'] ?? '');
}

class Goal {
  Goal(this.title, this.target, this.saved);
  final String title;
  final int target, saved;
  Map<String, dynamic> toJson() => {'title': title, 'target': target, 'saved': saved};
  factory Goal.fromJson(Map<String, dynamic> j) => Goal(j['title'] ?? '', j['target'] ?? 1, j['saved'] ?? 0);
}

class GanjinehApp extends StatefulWidget {
  const GanjinehApp({super.key});
  @override
  State<GanjinehApp> createState() => _GanjinehAppState();
}

class _GanjinehAppState extends State<GanjinehApp> {
  bool english = false, ready = false;
  List<Txn> transactions = [];
  List<Goal> goals = [];
  int openingBalance = 0;
  String tr(String fa, String en) => english ? en : fa;
  String money(int n) => NumberFormat.decimalPattern(english ? 'en_US' : 'fa_IR').format(n);

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    try {
      transactions = (jsonDecode(p.getString('transactions') ?? '[]') as List).map((e) => Txn.fromJson(Map<String, dynamic>.from(e))).toList();
      goals = (jsonDecode(p.getString('goals') ?? '[]') as List).map((e) => Goal.fromJson(Map<String, dynamic>.from(e))).toList();
      openingBalance = p.getInt('openingBalance') ?? 0;
    } catch (_) { transactions = []; goals = []; }
    if (mounted) setState(() => ready = true);
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('transactions', jsonEncode(transactions.map((e) => e.toJson()).toList()));
    await p.setString('goals', jsonEncode(goals.map((e) => e.toJson()).toList()));
    await p.setInt('openingBalance', openingBalance);
  }

  int get balance => openingBalance + transactions.fold(0, (s, t) => s + (t.income ? t.amount : -t.amount));
  int get totalIn => transactions.where((t) => t.income).fold(0, (s, t) => s + t.amount);
  int get totalOut => transactions.where((t) => !t.income).fold(0, (s, t) => s + t.amount);

  Future<void> addTransaction(bool income) async {
    final title = TextEditingController(), amount = TextEditingController();
    String category = tr('عمومی', 'General');
    final ok = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (c, refresh) => AlertDialog(
      title: Text(income ? tr('ثبت واریز', 'Add income') : tr('ثبت برداشت', 'Add expense')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: InputDecoration(labelText: tr('عنوان', 'Title'))),
        TextField(controller: amount, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr('مبلغ (تومان)', 'Amount (Toman)'))),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(value: category, decoration: InputDecoration(labelText: tr('دسته‌بندی', 'Category')), items: [tr('عمومی','General'), tr('پس‌انداز','Savings'), tr('خرید','Shopping'), tr('هدیه','Gift'), tr('سایر','Other')].map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: (v) => refresh(() => category = v ?? category)),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('لغو','Cancel'))), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('ثبت','Save')))],
    )));
    final value = int.tryParse(amount.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (ok == true && title.text.trim().isNotEmpty && value != null && value > 0) {
      setState(() => transactions.insert(0, Txn(title.text.trim(), value, income, category, DateFormat('yyyy/MM/dd').format(DateTime.now()))));
      await save();
    }
    title.dispose(); amount.dispose();
  }

  Future<void> addGoal() async {
    final title = TextEditingController(), target = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(tr('هدف جدید', 'New goal')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: InputDecoration(labelText: tr('نام هدف', 'Goal name'))),
        TextField(controller: target, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr('مبلغ هدف (تومان)', 'Target amount (Toman)'))),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('لغو','Cancel'))), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('ساخت هدف','Create goal')))],
    ));
    final value = int.tryParse(target.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (ok == true && title.text.trim().isNotEmpty && value != null && value > 0) {
      setState(() => goals.add(Goal(title.text.trim(), value, 0))); await save();
    }
    title.dispose(); target.dispose();
  }

  Future<void> contribute(Goal goal) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(
      title: Text(tr('افزودن به هدف', 'Add to goal')),
      content: TextField(controller: c, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr('مبلغ (تومان)', 'Amount (Toman)'))),
      actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: Text(tr('لغو','Cancel'))), FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(tr('افزودن','Add')))],
    ));
    final value = int.tryParse(c.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (ok == true && value != null && value > 0) {
      final i = goals.indexOf(goal);
      setState(() => goals[i] = Goal(goal.title, goal.target, goal.saved + value));
      await save();
    }
    c.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Ganjineh',
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: blue), scaffoldBackgroundColor: page, useMaterial3: true, fontFamily: 'Arial'),
    home: Directionality(textDirection: english ? ui.TextDirection.ltr : ui.TextDirection.rtl, child: Scaffold(
      appBar: AppBar(backgroundColor: navy, foregroundColor: Colors.white, title: const Text('◈ GANJINEH', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)), actions: [
        TextButton(onPressed: () => setState(() => english = !english), child: Text(english ? 'فارسی' : 'EN', style: const TextStyle(color: Colors.white))),
      ]),
      body: !ready ? const Center(child: CircularProgressIndicator()) : SafeArea(child: ListView(padding: const EdgeInsets.all(18), children: [
        Text(tr('داشبورد مالی', 'Financial dashboard'), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 14),
        Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, Color(0xFF263D78)]), borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('موجودی فعلی', 'Current balance'), style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Text(money(balance) + ' ' + tr('تومان','Toman'), style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.bold)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: _metric(tr('کل واریز','Total income'), totalIn, Colors.lightGreenAccent)),
            Expanded(child: _metric(tr('کل برداشت','Total expense'), totalOut, Colors.orangeAccent)),
          ]),
        ])),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _action(tr('واریز جدید','Add income'), Icons.add_circle, const Color(0xFF16845B), () => addTransaction(true))),
          const SizedBox(width: 10),
          Expanded(child: _action(tr('برداشت جدید','Add expense'), Icons.remove_circle, const Color(0xFFB94B54), () => addTransaction(false))),
        ]),
        const SizedBox(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(tr('هدف‌های من','My goals'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
          TextButton.icon(onPressed: addGoal, icon: const Icon(Icons.add), label: Text(tr('هدف جدید','New goal'))),
        ]),
        if (goals.isEmpty) _empty(tr('هنوز هدفی نساختی. اولین هدف پس‌اندازت را اضافه کن.','No goals yet. Add your first savings goal.')),
        ...goals.map((g) => Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(g.title, style: const TextStyle(fontWeight: FontWeight.bold))), IconButton(onPressed: () async { setState(() => goals.remove(g)); await save(); }, icon: const Icon(Icons.delete_outline, color: Colors.grey))]),
          Text(money(g.saved) + ' / ' + money(g.target) + ' ' + tr('تومان','Toman')),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: (g.saved / g.target).clamp(0.0, 1.0), minHeight: 8, borderRadius: BorderRadius.circular(8)),
          Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => contribute(g), child: Text(tr('افزودن پس‌انداز','Add savings')))),
        ])))),
        const SizedBox(height: 20),
        Text(tr('تراکنش‌های اخیر','Recent transactions'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
        if (transactions.isEmpty) _empty(tr('هنوز تراکنشی ثبت نشده است.','No transactions yet.')),
        ...transactions.take(30).map((t) => Card(color: Colors.white, elevation: 0, child: ListTile(
          leading: CircleAvatar(backgroundColor: t.income ? const Color(0xFFE2F5EC) : const Color(0xFFFFE9E9), child: Icon(t.income ? Icons.arrow_downward : Icons.arrow_upward, color: t.income ? Colors.green : Colors.red)),
          title: Text(t.title), subtitle: Text(t.category + ' • ' + t.date),
          trailing: Text((t.income ? '+' : '-') + money(t.amount), style: TextStyle(fontWeight: FontWeight.bold, color: t.income ? Colors.green : Colors.red)),
          onLongPress: () async { setState(() => transactions.remove(t)); await save(); },
        ))),
        const SizedBox(height: 12),
        Center(child: Text(tr('برای حذف تراکنش، آن را چند لحظه نگه دار.','Long-press a transaction to delete it.'), style: const TextStyle(color: Colors.grey, fontSize: 11))),
      ])),
    )),
  );

  Widget _metric(String label, int value, Color color) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    const SizedBox(height: 4),
    Text(money(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
  ]);
  Widget _action(String label, IconData icon, Color color, VoidCallback onTap) => FilledButton.icon(onPressed: onTap, icon: Icon(icon), label: Text(label), style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(vertical: 15)));
  Widget _empty(String text) => Container(width: double.infinity, padding: const EdgeInsets.all(18), margin: const EdgeInsets.only(top: 8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)));
}
