import 'package:flutter/material.dart';

class SongData {
  final String id;
  final String name;
  final String filePath; // Tên file trong assets/audio/
  final Color color;     // Màu hiển thị cho đẹp

  SongData({
    required this.id,
    required this.name,
    required this.filePath,
    required this.color
  });
}