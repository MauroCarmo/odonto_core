import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/app_validators.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isModoCadastro = false;
  bool _ocultarSenha = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submeter() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      if (_isModoCadastro) {
        await ref.read(authProvider.notifier).registrarUsuario(email, password);
      } else {
        await ref.read(authProvider.notifier).login(email, password);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_traduzirErroAuth(e.toString())),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  String _traduzirErroAuth(String erro) {
    if (erro.contains('Invalid login credentials')) {
      return 'E-mail ou senha incorretos.';
    }
    if (erro.contains('User already registered')) {
      return 'Este e-mail já está cadastrado.';
    }
    if (erro.contains('Password should be at least')) {
      return 'A senha deve ter pelo menos 6 caracteres.';
    }
    return 'Erro ao autenticar: $erro';
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.medical_services_outlined,
                          size: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _isModoCadastro
                              ? 'Criar Conta'
                              : 'Acesso ao Consultório',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isModoCadastro
                              ? 'Cadastre seu acesso para configurar sua clínica.'
                              : 'Entre com seu e-mail e senha para continuar.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: const Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 28),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'E-mail profissional',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: AppValidators.email,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _ocultarSenha,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) =>
                              authState.isLoading ? null : _submeter(),
                          decoration: InputDecoration(
                            labelText: 'Senha',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _ocultarSenha
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(() => _ocultarSenha = !_ocultarSenha);
                              },
                            ),
                          ),
                          validator: (v) => AppValidators.senha(
                            v,
                            validarComplexidade: _isModoCadastro,
                          )
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: authState.isLoading ? null : _submeter,
                          child: authState.isLoading
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _isModoCadastro ? 'Continuar' : 'Entrar',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: authState.isLoading
                              ? null
                              : () {
                                  _formKey.currentState?.reset();
                                  setState(() {
                                    _isModoCadastro = !_isModoCadastro;
                                  });
                                },
                          child: Text(
                            _isModoCadastro
                                ? 'Já possui conta? Fazer login'
                                : 'Primeiro acesso? Criar conta',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
