import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Visualizador 3D de ficheiros STL (ASCII e binário) em Flutter puro
/// (`CustomPainter` + `GestureDetector`, sem dependências externas).
class StlViewerScreen extends StatefulWidget {
  const StlViewerScreen({
    super.key,
    required this.ficheiro,
    required this.nome,
  });

  final File ficheiro;
  final String nome;

  @override
  State<StlViewerScreen> createState() => _StlViewerScreenState();
}

class _StlTriangle {
  const _StlTriangle(this.v0, this.v1, this.v2);
  final List<double> v0;
  final List<double> v1;
  final List<double> v2;
}

class _StlViewerScreenState extends State<StlViewerScreen> {
  late Future<List<_StlTriangle>> _futureTris;
  double _rotX = -0.55;
  double _rotY = 0.65;
  double _zoom = 1.0;

  @override
  void initState() {
    super.initState();
    _futureTris = _carregarStl();
  }

  Future<List<_StlTriangle>> _carregarStl() async {
    final bytes = await widget.ficheiro.readAsBytes();
    return _parseStl(bytes);
  }

  static List<_StlTriangle> _parseStl(Uint8List bytes) {
    final tris = <_StlTriangle>[];
    if (bytes.length >= 84) {
      final bd = ByteData.sublistView(bytes);
      final count = bd.getUint32(80, Endian.little);
      if (84 + count * 50 == bytes.length) {
        final step = math.max(1, count ~/ 15000);
        for (var i = 0; i < count; i += step) {
          final off = 84 + i * 50;
          final v0 = [
            bd.getFloat32(off + 12, Endian.little),
            bd.getFloat32(off + 16, Endian.little),
            bd.getFloat32(off + 20, Endian.little),
          ];
          final v1 = [
            bd.getFloat32(off + 24, Endian.little),
            bd.getFloat32(off + 28, Endian.little),
            bd.getFloat32(off + 32, Endian.little),
          ];
          final v2 = [
            bd.getFloat32(off + 36, Endian.little),
            bd.getFloat32(off + 40, Endian.little),
            bd.getFloat32(off + 44, Endian.little),
          ];
          tris.add(_StlTriangle(v0, v1, v2));
        }
        return tris;
      }
    }

    // Fallback ASCII STL
    final texto = String.fromCharCodes(bytes);
    final verts = <List<double>>[];
    for (final raw in texto.split('\n')) {
      final line = raw.trim();
      if (line.startsWith('vertex')) {
        final p = line.split(RegExp(r'\s+'));
        if (p.length >= 4) {
          verts.add([
            double.tryParse(p[1]) ?? 0,
            double.tryParse(p[2]) ?? 0,
            double.tryParse(p[3]) ?? 0,
          ]);
          if (verts.length == 3) {
            tris.add(_StlTriangle(verts[0], verts[1], verts[2]));
            verts.clear();
          }
        }
      }
    }
    return tris;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('3D · ${widget.nome}'),
        actions: [
          IconButton(
            tooltip: 'Repor vista',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {
              _rotX = -0.55;
              _rotY = 0.65;
              _zoom = 1.0;
            }),
          ),
        ],
      ),
      body: FutureBuilder<List<_StlTriangle>>(
        future: _futureTris,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erro ao ler STL: ${snapshot.error}'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final tris = snapshot.data ?? const [];
          if (tris.isEmpty) {
            return const Center(child: Text('Ficheiro STL sem geometria válida.'));
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  '${tris.length} triângulos · Arraste para rodar',
                  style: const TextStyle(color: LcdColors.muted, fontSize: 12),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onPanUpdate: (d) => setState(() {
                    _rotY += d.delta.dx * 0.012;
                    _rotX += d.delta.dy * 0.012;
                  }),
                  child: Container(
                    width: double.infinity,
                    color: const Color(0xFF10132B),
                    child: CustomPaint(
                      painter: _StlPainter(
                        tris: tris,
                        rotX: _rotX,
                        rotY: _rotY,
                        zoom: _zoom,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _zoom = math.max(0.3, _zoom * 0.8)),
                      icon: const Icon(Icons.zoom_out),
                      label: const Text('Zoom -'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _zoom = math.min(4.0, _zoom * 1.25)),
                      icon: const Icon(Icons.zoom_in),
                      label: const Text('Zoom +'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StlPainter extends CustomPainter {
  _StlPainter({
    required this.tris,
    required this.rotX,
    required this.rotY,
    required this.zoom,
  });

  final List<_StlTriangle> tris;
  final double rotX;
  final double rotY;
  final double zoom;

  @override
  void paint(Canvas canvas, Size size) {
    double minX = double.infinity, maxX = -double.infinity;
    double minY = double.infinity, maxY = -double.infinity;
    double minZ = double.infinity, maxZ = -double.infinity;

    for (final t in tris) {
      for (final v in [t.v0, t.v1, t.v2]) {
        if (v[0] < minX) minX = v[0];
        if (v[0] > maxX) maxX = v[0];
        if (v[1] < minY) minY = v[1];
        if (v[1] > maxY) maxY = v[1];
        if (v[2] < minZ) minZ = v[2];
        if (v[2] > maxZ) maxZ = v[2];
      }
    }

    final cx = (minX + maxX) / 2;
    final cy = (minY + maxY) / 2;
    final cz = (minZ + maxZ) / 2;
    final span = math.max(
      math.max(maxX - minX, maxY - minY),
      math.max(maxZ - minZ, 1.0),
    );
    final scale = (math.min(size.width, size.height) * 0.62 * zoom) / span;
    final cosX = math.cos(rotX), sinX = math.sin(rotX);
    final cosY = math.cos(rotY), sinY = math.sin(rotY);

    final projected = <_ProjTri>[];
    for (final t in tris) {
      final pts = <List<double>>[];
      var avgZ = 0.0;
      for (final v in [t.v0, t.v1, t.v2]) {
        final dx = v[0] - cx;
        final dy = v[1] - cy;
        final dz = v[2] - cz;
        final x1 = dx * cosY - dz * sinY;
        final z1 = dx * sinY + dz * cosY;
        final y2 = dy * cosX - z1 * sinX;
        final z2 = dy * sinX + z1 * cosX;
        pts.add([size.width / 2 + x1 * scale, size.height / 2 - y2 * scale, z2]);
        avgZ += z2;
      }
      final ax = pts[1][0] - pts[0][0], ay = pts[1][1] - pts[0][1], az = pts[1][2] - pts[0][2];
      final bx = pts[2][0] - pts[0][0], by = pts[2][1] - pts[0][1], bz = pts[2][2] - pts[0][2];
      final nx = ay * bz - az * by, ny = az * bx - ax * bz, nz = ax * by - ay * bx;
      final nl = math.sqrt(nx * nx + ny * ny + nz * nz);
      final light = nl > 0 ? ((nx * 0.35 - ny * 0.45 + nz * 0.82) / nl).abs() : 0.6;
      projected.add(_ProjTri(pts, avgZ / 3, math.min(1.0, 0.28 + light * 0.72)));
    }

    projected.sort((a, b) => a.z.compareTo(b.z));

    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = const Color(0x5510132B);

    for (final p in projected) {
      final path = Path()
        ..moveTo(p.pts[0][0], p.pts[0][1])
        ..lineTo(p.pts[1][0], p.pts[1][1])
        ..lineTo(p.pts[2][0], p.pts[2][1])
        ..close();
      fillPaint.color = Color.fromARGB(
        255,
        (228 * p.shade).round(),
        (197 * p.shade).round(),
        (36 * p.shade + 25 * (1 - p.shade)).round(),
      );
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StlPainter oldDelegate) =>
      oldDelegate.rotX != rotX || oldDelegate.rotY != rotY || oldDelegate.zoom != zoom;
}

class _ProjTri {
  const _ProjTri(this.pts, this.z, this.shade);
  final List<List<double>> pts;
  final double z;
  final double shade;
}
