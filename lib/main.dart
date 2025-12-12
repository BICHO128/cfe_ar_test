import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // Para debugPrint
import 'package:ar_flutter_plugin_plus/ar_flutter_plugin_plus.dart';
import 'package:ar_flutter_plugin_plus/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin_plus/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin_plus/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin_plus/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin_plus/models/ar_node.dart';
import 'package:ar_flutter_plugin_plus/datatypes/node_types.dart';
import 'package:vector_math/vector_math_64.dart' hide Colors;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CFE AR Test',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 0, 60, 255),
        ),
      ),
      home: const ARTestScreen(),
    );
  }
}

class ARTestScreen extends StatefulWidget {
  const ARTestScreen({super.key});

  @override
  State<ARTestScreen> createState() => _ARTestScreenState();
}

class _ARTestScreenState extends State<ARTestScreen> {
  ARSessionManager? arSessionManager;
  ARObjectManager? arObjectManager;
  ARAnchorManager? arAnchorManager;
  ARLocationManager? arLocationManager;

  bool _isARReady = false; // Flag para verificar si AR está listo
  ARNode? _currentNode; // Referencia al nodo para manipular
  double _scale = 0.5; // Escala inicial

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CFE AR Test'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Stack(
        children: [
          ARView(onARViewCreated: _onARViewCreated),
          if (!_isARReady)
            const Positioned(
              top: 100,
              left: 0,
              right: 0,
              child: Center(child: CircularProgressIndicator()),
            ),
          // Barra inferior con botones (no bloqueada por SnackBar)
          Positioned(
            bottom:
                80, // Elevada para no chocar con SnackBar (que aparece en bottom)
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildButton(Icons.add, 'Agregar', _addGLBModel),
                  _buildButton(Icons.remove, 'Quitar', _removeModel),
                  _buildButton(Icons.zoom_out, '-', () => _adjustScale(-0.1)),
                  Text(
                    'Escala: ${_scale.toStringAsFixed(1)}',
                  ), // Indicador visual
                  _buildButton(Icons.zoom_in, '+', () => _adjustScale(0.1)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButton(IconData icon, String label, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16, color: Colors.white),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, color: Colors.white),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
    );
  }

  void _onARViewCreated(
    ARSessionManager arSessionManager,
    ARObjectManager arObjectManager,
    ARAnchorManager arAnchorManager,
    ARLocationManager arLocationManager,
  ) {
    this.arSessionManager = arSessionManager;
    this.arObjectManager = arObjectManager;
    this.arAnchorManager = arAnchorManager;
    this.arLocationManager = arLocationManager;

    arSessionManager.onInitialize(
      showFeaturePoints: false,
      showPlanes: true, // Muestra planos para colocación
      customPlaneTexturePath: null,
      showWorldOrigin: false,
      handleTaps: true, // Para colocar por tap (opcional)
    );
    arObjectManager.onInitialize();

    // Espera estabilización de AR
    Future.delayed(const Duration(seconds: 3), () {
      setState(() {
        _isARReady = true;
      });
      debugPrint('AR listo');
    });
  }

  Future<void> _addGLBModel() async {
    if (arObjectManager == null || arSessionManager == null) {
      _showSnackBar('AR no listo. Espera.');
      return;
    }

    // Remueve modelo anterior si existe
    await _removeModel();

    final newNode = ARNode(
      type: NodeType.localGLTF2, // Para .glb local
      uri: "assets/models/carga_negativa.gltf",
      scale: Vector3(_scale, _scale, _scale), // Escala dinámica
      position: Vector3(0.0, 0.0, -1.0), // 1m frente
      rotation: Vector4(1.0, 0.0, 0.0, 0.0),
    );

    try {
      final didAddNode = await arObjectManager!.addNode(newNode);
      if (didAddNode == true) {
        _currentNode = newNode;
        debugPrint('Modelo cargado');
        _showSnackBar('¡Modelo visible! Apunta a una superficie.');
      } else {
        debugPrint('Fallo en addNode');
        _showSnackBar('Error de carga. Revisa GLB.');
      }
    } catch (e) {
      debugPrint('Excepción: $e');
      _showSnackBar('Error: $e');
    }
    setState(() {}); // Actualiza UI para escala
  }

  Future<void> _removeModel() async {
    if (_currentNode != null) {
      await arObjectManager?.removeNode(_currentNode!);
      _currentNode = null;
      _showSnackBar('Modelo removido.');
    } else {
      _showSnackBar('No hay modelo para quitar.');
    }
    setState(() {}); // Actualiza UI
  }

  void _adjustScale(double delta) {
    _scale = (_scale + delta).clamp(0.1, 2.0); // Límite razonable
    if (_currentNode != null) {
      _currentNode!.scale = Vector3(_scale, _scale, _scale);
      _showSnackBar('Escala: ${_scale.toStringAsFixed(1)}');
    } else {
      _showSnackBar('Agrega el modelo primero.');
    }
    setState(() {}); // Actualiza indicador de escala
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior:
            SnackBarBehavior.floating, // Fix: Floating para no bloquear bottom
        margin: const EdgeInsets.all(16.0), // Margen para no chocar con botones
      ),
    );
  }
}
