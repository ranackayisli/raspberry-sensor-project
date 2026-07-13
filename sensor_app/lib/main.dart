import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import 'dart:convert';
import 'dart:async';

const String API_BASE = "http://192.168.137.94:5000";

void main() => runApp(const SensorApp());

class SensorApp extends StatelessWidget {
  const SensorApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sensör Paneli',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF16A34A),
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
        fontFamily: 'Roboto',
      ),
      home: const Panel(),
    );
  }
}

class Panel extends StatefulWidget {
  const Panel({super.key});
  @override
  State<Panel> createState() => _PanelState();
}

class _PanelState extends State<Panel> {
  Map<String, dynamic> sonVeri = {};
  List<dynamic> gecmis = [];
  Timer? timer;
  bool baglantiVar = true;

  @override
  void initState() {
    super.initState();
    verileriCek();
    timer = Timer.periodic(const Duration(milliseconds: 500), (_) => verileriCek());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> verileriCek() async {
    try {
      final v = await http.get(Uri.parse("$API_BASE/veri")).timeout(const Duration(seconds: 5));
      final yeniVeri = json.decode(v.body);

      // Sistem KAPALIYSA: sadece durumu güncelle, geçmişi/grafiği dondur
      if (yeniVeri['durum'] == 'KAPALI') {
        setState(() {
          sonVeri = yeniVeri;
          baglantiVar = true;
        });
        return;
      }

      // Sistem AÇIK: geçmişi de çek, grafikleri güncelle
      final g = await http.get(Uri.parse("$API_BASE/gecmis")).timeout(const Duration(seconds: 5));
      setState(() {
        sonVeri = yeniVeri;
        gecmis = json.decode(g.body);
        baglantiVar = true;
      });
    } catch (e) {
      setState(() => baglantiVar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final durum = sonVeri['durum'] ?? '-';
    final acik = durum == 'ACIK';
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Row(children: const [
          Text('🌿 ', style: TextStyle(fontSize: 22)),
          Text('Sensör Paneli', style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.bold)),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Color(0xFF16A34A)), onPressed: verileriCek),
        ],
      ),
      body: !baglantiVar
          ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text(
              "Pi'ye bağlanılamadı.\nAynı WiFi'de misin? IP doğru mu? Sunucu açık mı?",
              textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 16))))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _durumKart(durum, acik),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _kart("Mesafe",
                      (sonVeri['mesafe'] != null && sonVeri['mesafe'] >= 0) ? "${sonVeri['mesafe']}" : "0",
                      "cm")),
                  const SizedBox(width: 12),
                  Expanded(child: _kart("Sıcaklık", "${sonVeri['sicaklik'] ?? '0'}", "°C")),
                ]),
                const SizedBox(height: 12),
                _kart("Basınç", "${sonVeri['basinc'] ?? '0'}", "hPa"),
                const SizedBox(height: 20),
                _tekGrafik("Mesafe (cm)", const Color(0xFF16A34A), "mesafe"),
                _tekGrafik("Sıcaklık (°C)", const Color(0xFFF59E0B), "sicaklik"),
                _tekGrafik("Basınç (hPa)", const Color(0xFF3B82F6), "basinc"),
                const SizedBox(height: 8),
                Center(child: Text("Son güncelleme: ${sonVeri['zaman'] ?? '0'}",
                    style: const TextStyle(color: Colors.grey, fontSize: 13))),
              ],
            ),
    );
  }

  Widget _durumKart(String durum, bool acik) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: acik ? const Color(0xFF16A34A) : Colors.red, width: 5)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Sistem Durumu", style: TextStyle(color: Colors.grey, fontSize: 14)),
        const SizedBox(height: 6),
        Text(durum, style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold,
            color: acik ? const Color(0xFF16A34A) : Colors.red)),
      ]),
    );
  }

  Widget _kart(String etiket, String deger, String birim) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: const Border(left: BorderSide(color: Color(0xFF16A34A), width: 5)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(etiket, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic,
          children: [
            Text(deger, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(width: 4),
            Text(birim, style: const TextStyle(color: Colors.grey, fontSize: 15)),
          ]),
      ]),
    );
  }

  Widget _tekGrafik(String baslik, Color renk, String anahtar) {
    final spots = <FlSpot>[];
    for (int i = 0; i < gecmis.length; i++) {
      final deger = (gecmis[i][anahtar] ?? 0).toDouble();
      if (deger >= 0) spots.add(FlSpot(i.toDouble(), deger));
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      height: 200,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(baslik, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: renk)),
        const SizedBox(height: 12),
        Expanded(
          child: spots.isEmpty
              ? const Center(child: Text("Veri yok. Sistemi başlat.", style: TextStyle(color: Colors.grey)))
              : LineChart(LineChartData(
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      color: renk,
                      isCurved: true,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: true, color: renk.withOpacity(0.1)),
                    ),
                  ],
                  titlesData: const FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 42)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: false),
                )),
        ),
      ]),
    );
  }
}