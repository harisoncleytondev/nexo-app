import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import 'home_shell.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _guestLoading = false;

  void _openAuthSheet(BuildContext context, {required bool isRegister}) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? errorMsg;
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isRegister ? 'Criar nova conta' : 'Entrar no Nexo',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isRegister
                        ? 'Seus dados financeiros serão salvos com segurança no PostgreSQL.'
                        : 'Acesse suas contas, cartões, agenda e assistente financeiro.',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  if (isRegister) ...[
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nome completo',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'E-mail',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Senha (mínimo 6 caracteres)',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Text(errorMsg!, style: const TextStyle(color: AppColors.expense, fontSize: 13)),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            final email = emailCtrl.text.trim();
                            final pass = passCtrl.text;
                            final name = nameCtrl.text.trim();
                            if (isRegister && name.isEmpty) {
                              setModalState(() => errorMsg = 'Informe seu nome para criar a conta.');
                              return;
                            }
                            if (!email.contains('@')) {
                              setModalState(() => errorMsg = 'Informe um endereço de e-mail válido.');
                              return;
                            }
                            if (pass.length < 6) {
                              setModalState(() => errorMsg = 'A senha deve ter pelo menos 6 caracteres.');
                              return;
                            }

                            setModalState(() {
                              submitting = true;
                              errorMsg = null;
                            });
                            try {
                              if (isRegister) {
                                await nexoStore.authenticateRegister(name, email, pass);
                              } else {
                                await nexoStore.authenticateLogin(email, pass);
                              }
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (!context.mounted) return;
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(builder: (_) => const HomeShell()),
                              );
                            } catch (e) {
                              setModalState(() {
                                submitting = false;
                                errorMsg = e.toString();
                              });
                            }
                          },
                    child: submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(isRegister ? 'Criar conta e entrar' : 'Entrar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _enterAsGuest() async {
    setState(() => _guestLoading = true);
    try {
      await nexoStore.authenticateGuest();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível conectar ao servidor: $e')),
      );
    } finally {
      if (mounted) setState(() => _guestLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 46,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Nexo',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.8),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Gestão financeira pessoal, cartões, agenda e tarefas com inteligência própria.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.45),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () => _openAuthSheet(context, isRegister: false),
                    child: const Text('Entrar'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _openAuthSheet(context, isRegister: true),
                    child: const Text('Criar conta'),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: TextButton(
                      onPressed: _guestLoading ? null : _enterAsGuest,
                      child: _guestLoading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text(
                              'Continuar sem conta (Modo Local)',
                              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
