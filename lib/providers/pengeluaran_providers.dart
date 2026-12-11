import 'package:flutter/material.dart';

import '../models/pengeluaran.dart';
import '../services/database_helper.dart';

class PengeluaranProvider extends ChangeNotifier {
  List<Pengeluaran> _data = [];

  bool _isLoading = false;
  String? _error;

  List<Pengeluaran> get data => _data;
  bool get isLoading => _isLoading;
  String? get error => _error;

  double get totalPengeluaran {
    return _data.fold<double>(0.0, (total, item) => total + item.nominal);
  }

  Future<void> ambilData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _data = await DatabaseHelper.instance.getSemuaPengeluaran();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> tambah(Pengeluaran item) async {
    try {
      await DatabaseHelper.instance.tambahPengeluaran(item);
      await ambilData();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> ubah(Pengeluaran item) async {
    try {
      await DatabaseHelper.instance.ubahPengeluaran(item);
      await ambilData();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> hapus(int id) async {
    try {
      await DatabaseHelper.instance.hapusPengeluaran(id);
      await ambilData();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
