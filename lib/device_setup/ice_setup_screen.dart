import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import '../gasmon/gas_theme.dart';
import '../gasmon/scale_connection_identity.dart';
import '../models/device.dart';
import '../onboarding/setup_flow_frame.dart';
import '../widgets/mobile_forms.dart';
import 'ice_firmware_config.dart';
import 'ice_setup_api.dart';

/// Installer workflow: create a private header, flash it, then verify MQTT.
/// Wi-Fi credentials and the issued MQTT password stay in memory only.
class IceSetupScreen extends StatefulWidget {
  const IceSetupScreen(
      {super.key, required this.device, this.api = const IceSetupApi()});
  final Device device;
  final IceSetupApi api;
  @override
  State<IceSetupScreen> createState() => _IceSetupScreenState();
}

class _IceSetupScreenState extends State<IceSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _ssid = TextEditingController();
  final _password = TextEditingController();
  IceFirmwareConfig? _config;
  DateTime? _startedAt;
  int _step = 0;
  bool _busy = false, _statusLoaded = false, _issued = false;
  bool _replace = false, _openNetwork = false, _showPassword = false;
  bool _copied = false, _confirmed = false;
  String? _error, _notice;

  @override
  void initState() {
    super.initState();
    _readStatus();
  }

  @override
  void dispose() {
    _ssid.dispose();
    _password.dispose();
    super.dispose();
  }

  String _message(Object e) => e is IceSetupException
      ? e.message
      : e is FormatException
          ? e.message
          : 'Could not complete this step. Check your connection and try again.';

  Future<void> _readStatus() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final status = await widget.api.status(widget.device);
      if (!mounted) return;
      setState(() {
        _issued = status['issued'] == true;
        _statusLoaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _generate() async {
    if (_busy || !_statusLoaded || !(_form.currentState?.validate() ?? false)) {
      return;
    }
    if (_config != null) {
      setState(() => _step = 1);
      return;
    }
    if (_issued && !_replace) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    // Capture before the request; a response can arrive immediately after issue.
    _startedAt = DateTime.now().toUtc();
    try {
      final config = await widget.api.issue(widget.device);
      if (!mounted) return;
      setState(() {
        _config = config;
        _step = 1;
        _issued = true;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error =
              '${_message(e)} The server may already have replaced the login. Check its status before generating again.';
          _statusLoaded = false;
          _replace = false;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(
          text: _config!.header(
              ssid: _ssid.text,
              wifiPassword: _openNetwork ? '' : _password.text)));
      if (mounted) {
        setState(() {
          _copied = true;
          _notice =
              'Private header copied. Paste it into artic_device_config.h on your flashing computer.';
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  Future<void> _check() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final status = await widget.api.status(widget.device);
      if (!mounted) return;
      final confirmed = iceConnectionConfirmed(status,
          registeredId: widget.device.id!,
          deviceId: widget.device.deviceId,
          startedAt: _startedAt!,
          now: DateTime.now().toUtc());
      setState(() {
        _confirmed = confirmed;
        _notice = confirmed
            ? 'Authenticated message received for this board. Now check its sensor readings in the dashboard.'
            : 'Waiting for a fresh authenticated message. Keep the flashed board powered on; confirmation can take up to five minutes. Then check again.';
      });
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _text(String value, {bool heading = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(value,
          style: SetupFlowFrame.text(heading ? 24 : 15,
              weight: heading ? FontWeight.w700 : FontWeight.w400)));

  Widget _card(IconData icon, String title, String body) => Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: GasPalette.panelAlt,
          border: Border.all(color: GasPalette.border),
          borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: GasPalette.series),
        const SizedBox(height: 12),
        Text(title, style: SetupFlowFrame.text(17, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(body, style: SetupFlowFrame.text(14)),
      ]));

  Widget _prepare() => Material(
      color: GasPalette.panel,
      child: Form(
          key: _form,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _text('One board. Its own connection.', heading: true),
            _text(
                'Prepare the Wi-Fi and MQTT settings for your installer to put into the firmware before flashing. No Bluetooth pairing is needed.'),
            _card(Iconsax.cpu, widget.device.name,
                'Device: ${widget.device.deviceId}\nClient ID: ${assignedScaleClientId(widget.device.id)}\nTopic: device3/${widget.device.deviceId}/data'),
            TextFormField(
                controller: _ssid,
                onChanged: (_) => setState(() => _copied = false),
                autocorrect: false,
                decoration: mobileInputDecoration(
                    context,
                    const InputDecoration(
                        labelText: 'Wi-Fi name (SSID)',
                        helperText:
                            'Use the network available at the installation.')),
                validator: (v) => v == null ||
                        v.isEmpty ||
                        utf8.encode(v).length > 32 ||
                        v.contains('\u0000')
                    ? 'Enter a Wi-Fi name of 1–32 bytes.'
                    : null),
            const SizedBox(height: 18),
            if (!_openNetwork)
              TextFormField(
                  controller: _password,
                  onChanged: (_) => setState(() => _copied = false),
                  obscureText: !_showPassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: mobileInputDecoration(
                      context,
                      InputDecoration(
                          labelText: 'Wi-Fi password',
                          suffixIcon: IconButton(
                              tooltip: _showPassword
                                  ? 'Hide password'
                                  : 'Show password',
                              onPressed: () => setState(
                                  () => _showPassword = !_showPassword),
                              icon: Icon(_showPassword
                                  ? Iconsax.eye_slash
                                  : Iconsax.eye)))),
                  validator: (v) => v == null ||
                          v.isEmpty ||
                          v.contains('\u0000')
                      ? 'Enter the network password, or select an open network.'
                      : null),
            CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _openNetwork,
                onChanged: (v) => setState(() {
                      _openNetwork = v!;
                      _copied = false;
                    }),
                title: const Text('This is an open Wi-Fi network')),
            if (_issued && _config == null) ...[
              _card(Iconsax.info_circle, 'This board already has a login',
                  'Generating settings replaces its MQTT password. Its existing firmware will stop reconnecting until you flash the new settings.'),
              CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _replace,
                  onChanged: (v) => setState(() => _replace = v!),
                  title: const Text(
                      'I am ready to replace the login and reflash this board.')),
            ],
            _text(
                'Wi-Fi details stay on this screen. The copied header contains passwords: transfer it privately and keep it out of Git.'),
            if (!_statusLoaded && !_busy)
              OutlinedButton(
                  onPressed: _readStatus,
                  child: const Text('Check login status')),
          ])));

  Widget _flash() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _text('Copy, compile and flash', heading: true),
        _card(Iconsax.document_code, '1 · Create the configuration file',
            'Copy the private header below into artic_device_config.h alongside the firmware. This is configuration, not a complete firmware sketch.'),
        _card(Iconsax.code, '2 · Use these settings in the firmware',
            'Include the header. Use ARTIC_WIFI_SSID and ARTIC_WIFI_PASSWORD for Wi-Fi. Use all ARTIC_MQTT_* values for the secure MQTT connection and publish topic. Use ARTIC_DEVICE_ID in each reading.'),
        _card(Iconsax.cpu, '3 · Flash this board only',
            'Compile with TLS on port 8883 and a trusted CA certificate. Replace the shared client ID and login. Flash ${widget.device.deviceId}, then restart it.'),
        SelectableText(
            'Client ID\n${_config!.clientId}\n\nPublish topic\n${_config!.topic}',
            style: SetupFlowFrame.text(14)),
        const SizedBox(height: 16),
        OutlinedButton.icon(
            onPressed: _copy,
            icon: const Icon(Iconsax.copy),
            label: Text(_copied
                ? 'Copy private header again'
                : 'Copy private firmware header')),
        _text(
            'Each board needs its own header. Copying again does not replace its login. Passwords are kept only while this screen is open and in your clipboard after copying.'),
      ]);

  Widget _verify() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _text(
            _confirmed
                ? 'Your board has checked in'
                : 'Let’s check the connection',
            heading: true),
        _card(
            _confirmed ? Iconsax.tick_circle : Iconsax.wifi,
            _confirmed
                ? 'Authenticated message received'
                : 'Power on the flashed board',
            _confirmed
                ? 'This confirms the board’s secure MQTT connection, not the accuracy of its sensors. Check all probes and run both ice machines together before handing over.'
                : 'The app checks for a new authenticated message on this device’s own topic. Old readings and shared-topic messages do not count.'),
        _text('Device: ${widget.device.deviceId}\nTopic: ${_config!.topic}'),
        OutlinedButton.icon(
            onPressed: _busy ? null : _check,
            icon: const Icon(Iconsax.refresh),
            label: const Text('Check connection')),
        TextButton(
            onPressed: () => setState(() {
                  _step = 1;
                  _notice = null;
                }),
            child: const Text('Back to firmware instructions')),
      ]);

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: SetupFlowFrame(
          title: 'Set up ice connection',
          deviceType: 'device3',
          deviceLabel: widget.device.name,
          steps: const ['Prepare', 'Flash', 'Check'],
          step: _step,
          complete: _confirmed,
          busy: _busy,
          onClose: _busy ? null : () => Navigator.of(context).pop(),
          onBack: _busy || _step == 0
              ? null
              : () => setState(() {
                    _step--;
                    _notice = null;
                  }),
          body:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: switch (_step) {
                      0 => _prepare(),
                      1 => _flash(),
                      _ => _verify()
                    })),
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Semantics(
                  liveRegion: true,
                  child: _card(
                      Iconsax.info_circle, 'Setup needs attention', _error!)),
            if (_notice != null)
              Semantics(
                  liveRegion: true,
                  child: _card(
                      Iconsax.info_circle, 'Connection update', _notice!)),
          ]),
          footer: FilledButton(
            onPressed: _busy
                ? null
                : _step == 0
                    ? (_statusLoaded &&
                            (!_issued || _replace || _config != null)
                        ? _generate
                        : null)
                    : _step == 1
                        ? (_copied
                            ? () => setState(() {
                                  _step = 2;
                                  _notice = null;
                                })
                            : null)
                        : () => Navigator.of(context).pop(),
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(_step == 0
                    ? (_config == null
                        ? 'Generate firmware settings'
                        : 'Continue with these settings')
                    : _step == 1
                        ? 'I have flashed the board'
                        : _confirmed
                            ? 'Done'
                            : 'Finish later')),
          ),
        ),
      );
}
