// PawAlert - Pantalla 0: Entrar / Crear cuenta (correo y contraseña)
import 'package:flutter/material.dart';

import '../data/paw_store.dart';
import '../data/pocketbase_backend.dart';
import '../data/settings.dart';
import '../services/notificaciones.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';

class PantallaLogin extends StatefulWidget {
  // Mensaje a mostrar al abrir (ej. "no se pudo conectar").
  final String? initialError;

  const PantallaLogin({super.key, this.initialError});

  @override
  State<PantallaLogin> createState() => _PantallaLoginState();
}

class _PantallaLoginState extends State<PantallaLogin> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _colonia = TextEditingController();
  final _server = TextEditingController(text: AppSettings.instance.serverUrl);
  bool _register = false;
  bool _loading = false;
  bool _showPassword = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.initialError;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _colonia.dispose();
    _server.dispose();
    super.dispose();
  }

  String? _validate() {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Escribe un correo válido';
    }
    if (_password.text.length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres';
    }
    if (_register && _name.text.trim().isEmpty) {
      return 'Escribe tu nombre';
    }
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final settings = AppSettings.instance;
    try {
      await settings.setServerUrl(_server.text);
      final backend = await PocketBaseBackend.connect(settings.serverUrl);
      if (_register) {
        await backend.signUp(
          email: _email.text,
          password: _password.text,
          name: _name.text.trim(),
          colonia: _colonia.text.trim(),
        );
      } else {
        await backend.signIn(_email.text, _password.text);
      }
      await settings.setDemoMode(false);
      await PawStore.instance.attach(backend);
      await LocalNotifications.requestPermission();
    } on BackendException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo conectar: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _demo() async {
    await AppSettings.instance.setDemoMode(true);
    await PawStore.instance.startDemo();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.pets,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'PawAlert',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _register
                          ? 'Crea tu cuenta para avisar y recibir alertas de tu barrio'
                          : 'Entra para ver las alertas de tu barrio',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Entrar')),
                        ButtonSegment(value: true, label: Text('Crear cuenta')),
                      ],
                      selected: {_register},
                      onSelectionChanged: (s) => setState(() {
                        _register = s.first;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 18),
                    if (_register) ...[
                      PawTextField(
                        controller: _name,
                        hint: 'Tu nombre',
                        icon: Icons.person_outline,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                      ),
                      const SizedBox(height: 12),
                      PawTextField(
                        controller: _colonia,
                        hint: 'Tu colonia (ej. Roma Norte, CDMX)',
                        icon: Icons.home_outlined,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 12),
                    ],
                    PawTextField(
                      controller: _email,
                      hint: 'Correo electrónico',
                      icon: Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                    ),
                    const SizedBox(height: 12),
                    PawTextField(
                      controller: _password,
                      hint: 'Contraseña (mínimo 8 caracteres)',
                      icon: Icons.lock_outline,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      autofillHints: [
                        _register
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      suffix: IconButton(
                        tooltip: _showPassword ? 'Ocultar' : 'Mostrar',
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.lostBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.lostFg,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    PrimaryButton(
                      label: _register ? 'Crear cuenta' : 'Entrar',
                      icon: _register
                          ? Icons.person_add_alt_1_outlined
                          : Icons.login_rounded,
                      loading: _loading,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _loading ? null : _demo,
                      child: const Text('Probar sin servidor (modo demo)'),
                    ),
                    const SizedBox(height: 8),
                    Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(
                          'Servidor',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                        subtitle: Text(
                          AppSettings.instance.serverUrl,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        children: [
                          PawTextField(
                            controller: _server,
                            hint: 'http://192.168.1.50:8090',
                            icon: Icons.dns_outlined,
                            keyboardType: TextInputType.url,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Es la dirección de la computadora donde corre '
                            'backend/iniciar_servidor.sh (ver README). '
                            'Todos los teléfonos deben usar la misma.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
