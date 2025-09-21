import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Inter',
        useMaterial3: true,
      ),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  BluetoothDevice? device;
  BluetoothCharacteristic? characteristic;
  bool ledOn = false;
  bool isScanning = false;
  String connectionStatus = "No conectado";

  void scanAndConnect() async {
    setState(() {
      isScanning = true;
      connectionStatus = "Escaneando...";
    });
    
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));

    FlutterBluePlus.scanResults.listen((results) async {
      for (ScanResult r in results) {
        if (r.device.name == "ESP32_LED_BLE") {
          await FlutterBluePlus.stopScan();
          device = r.device;
          
          setState(() {
            connectionStatus = "Conectando...";
          });
          
          await device!.connect();
          
          setState(() {
            connectionStatus = "Descubriendo servicios...";
          });
          
          var services = await device!.discoverServices();
          for (var s in services) {
            for (var c in s.characteristics) {
              if (c.uuid.toString() ==
                  "beb5483e-36e1-4688-b7f5-ea07361b26a8") {
                characteristic = c;
                
                setState(() {
                  isScanning = false;
                  connectionStatus = "Conectado";
                });
              }
            }
          }
        }
      }
    });

    // Si no se encuentra el dispositivo después del timeout
    Future.delayed(const Duration(seconds: 5), () {
      if (characteristic == null && isScanning) {
        setState(() {
          isScanning = false;
          connectionStatus = "Dispositivo no encontrado";
        });
      }
    });
  }

  void toggleLED() {
    if (characteristic != null) {
      ledOn = !ledOn;
      characteristic!.write(ledOn ? "ON".codeUnits : "OFF".codeUnits);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Control LED ESP32"),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        elevation: 0,
      ),
      body: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).colorScheme.primaryContainer,
              Theme.of(context).colorScheme.background,
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Estado de conexión
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: characteristic != null 
                        ? Colors.green 
                        : isScanning 
                          ? Colors.orange 
                          : Colors.grey,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    connectionStatus,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Ilustración del LED
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ledOn 
                  ? Colors.yellow.withOpacity(0.3)
                  : Colors.grey.withOpacity(0.2),
                border: Border.all(
                  color: ledOn ? Colors.amber : Colors.grey,
                  width: 3,
                ),
                boxShadow: ledOn
                  ? [
                      BoxShadow(
                        color: Colors.yellow.withOpacity(0.4),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ]
                  : [],
              ),
              child: Icon(
                Icons.lightbulb,
                size: 60,
                color: ledOn ? Colors.amber : Colors.grey,
              ),
            ),
            
            const SizedBox(height: 30),
            
            // Texto de estado del LED
            Text(
              ledOn ? "LED ENCENDIDO" : "LED APAGADO",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onBackground,
                letterSpacing: 1.2,
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Botones de acción
            Column(
              children: [
                // Botón de conexión
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: characteristic == null && !isScanning ? scanAndConnect : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: isScanning
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            "CONECTAR DISPOSITIVO",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Botón de control LED
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: characteristic != null ? toggleLED : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ledOn
                          ? Theme.of(context).colorScheme.errorContainer
                          : Theme.of(context).colorScheme.primaryContainer,
                      foregroundColor: ledOn
                          ? Theme.of(context).colorScheme.onErrorContainer
                          : Theme.of(context).colorScheme.onPrimaryContainer,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: Text(
                      ledOn ? "APAGAR LED" : "ENCENDER LED",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 30),
            
            // Información adicional
            Text(
              "Asegúrate de que tu ESP32 esté encendido\n y con Bluetooth activado",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.outline,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}