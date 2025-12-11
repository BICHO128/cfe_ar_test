import 'package:flutter/material.dart';
// Para debugPrint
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
          Positioned(
            bottom: 32,
            right: 32,
            child: FloatingActionButton(
              onPressed: _isARReady ? _addGLBModel : null,
              tooltip: 'Agregar modelo .glb',
              child: const Icon(Icons.add),
            ),
          ),
        ],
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

    final newNode = ARNode(
      type: NodeType.localGLTF2, // Para .glb local
      uri: "assets/models/carga_negativa.gltf",
      scale: Vector3(0.5, 0.5, 0.5), // Ajusta si es grande/pequeño
      position: Vector3(0.0, 0.0, -1.0), // 1m frente
      rotation: Vector4(1.0, 0.0, 0.0, 0.0),
    );

    try {
      final didAddNode = await arObjectManager!.addNode(newNode);
      if (didAddNode == true) {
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
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
