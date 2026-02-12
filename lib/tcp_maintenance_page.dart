import 'dart:io';
import 'package:flutter/material.dart';

/// Maintenance app: connect to mbed over WiFi and control system + components.
/// Commands: SYSTEM_STOP, SYSTEM_START, FAN_OFF, FAN_ON, LIGHT_OFF, LIGHT_ON, LEDBAR_OFF, LEDBAR_ON.
class TcpMaintenancePage extends StatefulWidget {
  const TcpMaintenancePage({super.key});

  @override
  State<TcpMaintenancePage> createState() => _TcpMaintenancePageState();
}

class _TcpMaintenancePageState extends State<TcpMaintenancePage> {
  Socket? _socket;
  bool _isConnecting = false;
  String? _lastError;
  String? _lastMessage;

  // Change this to your mbed's IP if different.
  final String _ipAddress = "10.109.43.196";
  static const int _port = 80;

  void _sendCommand(String command) {
    if (_socket == null) {
      setState(() => _lastError = "Not connected. Connect first.");
      return;
    }
    try {
      _socket!.write("$command\n");
      setState(() {
        _lastMessage = "Sent: $command";
        _lastError = null;
      });
    } catch (e) {
      setState(() {
        _lastError = "Send failed: $e";
        _lastMessage = null;
      });
    }
  }

  Future<void> _connect() async {
    if (_socket != null) return;
    setState(() {
      _isConnecting = true;
      _lastError = null;
      _lastMessage = null;
    });
    try {
      _socket = await Socket.connect(_ipAddress, _port);
      setState(() {
        _isConnecting = false;
        _lastMessage = "Connected to mbed";
        _lastError = null;
      });
    } catch (e) {
      setState(() {
        _isConnecting = false;
        _lastError = "Connection failed: $e";
        _lastMessage = null;
      });
    }
  }

  void _disconnect() {
    _socket?.destroy();
    _socket = null;
    setState(() {
      _lastMessage = "Disconnected";
      _lastError = null;
    });
  }

  @override
  void dispose() {
    _socket?.destroy();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool connected = _socket != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Maintenance control"),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildConnectionCard(context, connected),
              const SizedBox(height: 20),
              _buildSystemCard(context, connected),
              const SizedBox(height: 16),
              _buildFanCard(context, connected),
              const SizedBox(height: 16),
              _buildLightCard(context, connected),
              const SizedBox(height: 16),
              _buildLedBarCard(context, connected),
              const SizedBox(height: 20),
              if (_lastMessage != null || _lastError != null) _buildStatus(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionCard(BuildContext context, bool connected) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Device: $_ipAddress:$_port", style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            if (_isConnecting)
              const Center(child: CircularProgressIndicator())
            else if (!connected)
              ElevatedButton.icon(
                onPressed: _connect,
                icon: const Icon(Icons.wifi),
                label: const Text("Connect to mbed"),
              )
            else
              Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green.shade700, size: 20),
                  const SizedBox(width: 8),
                  Text("Connected", style: TextStyle(color: Colors.green.shade700)),
                  const Spacer(),
                  TextButton(onPressed: _disconnect, child: const Text("Disconnect")),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemCard(BuildContext context, bool connected) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "System",
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: connected ? () => _sendCommand("SYSTEM_STOP") : null,
                    icon: const Icon(Icons.stop_circle),
                    label: const Text("Stop all"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: connected ? () => _sendCommand("SYSTEM_START") : null,
                    icon: const Icon(Icons.play_circle),
                    label: const Text("Start"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              "Stop = maintenance mode (all off). Start = normal operation.",
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFanCard(BuildContext context, bool connected) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.ac_unit, size: 20),
                const SizedBox(width: 8),
                Text("Fan", style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: connected ? () => _sendCommand("FAN_OFF") : null,
                    child: const Text("Off"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: connected ? () => _sendCommand("FAN_ON") : null,
                    child: const Text("On (auto)"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLightCard(BuildContext context, bool connected) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb_outline, size: 20),
                const SizedBox(width: 8),
                Text("Light (RGB)", style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: connected ? () => _sendCommand("LIGHT_OFF") : null,
                    child: const Text("Off"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: connected ? () => _sendCommand("LIGHT_ON") : null,
                    child: const Text("On"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLedBarCard(BuildContext context, bool connected) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.view_agenda_outlined, size: 20),
                const SizedBox(width: 8),
                Text("LED bar", style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: connected ? () => _sendCommand("LEDBAR_OFF") : null,
                    child: const Text("Off"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: connected ? () => _sendCommand("LEDBAR_ON") : null,
                    child: const Text("On (auto)"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatus(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_lastError != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _lastError!,
                    style: TextStyle(color: Colors.red.shade900),
                  ),
                ),
              ],
            ),
          ),
        if (_lastMessage != null && _lastError == null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.green.shade700, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _lastMessage!,
                    style: TextStyle(color: Colors.green.shade900),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

