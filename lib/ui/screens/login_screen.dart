import 'package:flutter/material.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../services/auth_service.dart';
import 'map_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Controllers para Cadastro
  final _regFormKey = GlobalKey<FormState>();
  final _regNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPhoneController = TextEditingController();
  final _regPasswordController = TextEditingController();

  // Controllers para Login
  final _loginFormKey = GlobalKey<FormState>();
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  bool _obscureLoginPassword = true;
  bool _obscureRegisterPassword = true;

  // Máscara oficial brasileira de telefone celular: (99) 99999-9999
  final _phoneMaskFormatter = MaskTextInputFormatter(
    mask: '(##) #####-####',
    filter: {"#": RegExp(r'[0-9]')},
    type: MaskAutoCompletionType.lazy,
  );

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _regNameController.dispose();
    _regEmailController.dispose();
    _regPhoneController.dispose();
    _regPasswordController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    super.dispose();
  }

  void _submitRegister() async {
    if (!_regFormKey.currentState!.validate()) return;

    final auth = Provider.of<AuthService>(context, listen: false);
    final success = await auth.register(
      name: _regNameController.text,
      email: _regEmailController.text,
      phone: _regPhoneController.text,
      password: _regPasswordController.text,
    );

    if (mounted) {
      if (success) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MapScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(auth.errorMessage ?? 'Erro ao realizar cadastro. Tente novamente.'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _submitLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;

    final auth = Provider.of<AuthService>(context, listen: false);
    final success = await auth.login(
      email: _loginEmailController.text,
      password: _loginPasswordController.text,
    );

    if (mounted) {
      if (success) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MapScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(auth.errorMessage ?? 'email ou senha errada, tente novamente!'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _quickGuestAccess() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.register(
      name: 'Explorador Belém',
      email: 'explorador@mapadescoberta.app',
      phone: '(91) 98123-4567',
      password: 'senha123456',
    );
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MapScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // LOGO E ÍCONE DO JOGO
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.4),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primary, Color(0xFF0284C7)],
                          ),
                        ),
                        child: const Center(
                          child: Text('🧭', style: TextStyle(fontSize: 42)),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'DESBRAVÔ',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.5,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Desbrave o mundo real, revele a névoa e encontre amigos',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 24),

                // TAB BAR (Entrar / Cadastrar)
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AppColors.primary,
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    indicator: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    labelColor: const Color(0xFF0F172A),
                    unselectedLabelColor: AppColors.textSecondary,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                    tabs: const [
                      Tab(text: 'Criar Conta'),
                      Tab(text: 'Já Tenho Conta'),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // CONTEÚDO DAS ABAS
                SizedBox(
                  height: 420,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // ABA 1: CADASTRO COM E-MAIL E TELEFONE OBRIGATÓRIOS
                      _buildRegisterForm(auth),

                      // ABA 2: LOGIN
                      _buildLoginForm(auth),
                    ],
                  ),
                ),

                // ACESSO RÁPIDO PARA TESTE DIRETO
                TextButton.icon(
                  onPressed: _quickGuestAccess,
                  icon: const Icon(Icons.flash_on_rounded,
                      color: AppColors.secondary, size: 16),
                  label: const Text(
                    'Entrada Rápida de Demonstração',
                    style: TextStyle(color: AppColors.secondary, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterForm(AuthService auth) {
    return Form(
      key: _regFormKey,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        children: [
          // NOME
          TextFormField(
            controller: _regNameController,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration(
              label: 'Nome de Explorador *',
              hint: 'Ex: Arthur Pendelton',
              icon: Icons.person_rounded,
            ),
            validator: auth.validateName,
          ),
          const SizedBox(height: 12),

          // E-MAIL (OBRIGATÓRIO)
          TextFormField(
            controller: _regEmailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration(
              label: 'E-mail Obrigatório *',
              hint: 'seu@email.com',
              icon: Icons.email_rounded,
            ),
            validator: auth.validateEmail,
          ),
          const SizedBox(height: 12),

          // TELEFONE (OBRIGATÓRIO COM MÁSCARA)
          TextFormField(
            controller: _regPhoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [_phoneMaskFormatter],
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration(
              label: 'Telefone Celular Obrigatório *',
              hint: '(91) 98765-4321',
              icon: Icons.phone_android_rounded,
            ),
            validator: auth.validatePhone,
          ),
          const SizedBox(height: 12),

          // SENHA
          TextFormField(
            controller: _regPasswordController,
            obscureText: _obscureRegisterPassword,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration(
              label: 'Senha *',
              hint: 'Mínimo de 6 dígitos',
              icon: Icons.lock_rounded,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureRegisterPassword
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscureRegisterPassword = !_obscureRegisterPassword;
                  });
                },
              ),
            ),
            validator: auth.validatePassword,
          ),
          const SizedBox(height: 20),

          // BOTÃO CRIAR CONTA
          ElevatedButton(
            onPressed: auth.isLoading ? null : _submitRegister,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: const Color(0xFF0F172A),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: auth.isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Text(
                    'Cadastrar e Começar Expedição',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm(AuthService auth) {
    return Form(
      key: _loginFormKey,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        children: [
          // E-MAIL
          TextFormField(
            controller: _loginEmailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration(
              label: 'E-mail Cadastrado *',
              hint: 'seu@email.com',
              icon: Icons.email_rounded,
            ),
            validator: auth.validateEmail,
          ),
          const SizedBox(height: 14),

          // SENHA
          TextFormField(
            controller: _loginPasswordController,
            obscureText: _obscureLoginPassword,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration(
              label: 'Senha *',
              hint: 'Sua senha',
              icon: Icons.lock_rounded,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureLoginPassword
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscureLoginPassword = !_obscureLoginPassword;
                  });
                },
              ),
            ),
            validator: (v) =>
                v == null || v.isEmpty ? 'Informe sua senha' : null,
          ),
          const SizedBox(height: 24),

          // BOTÃO ENTRAR
          ElevatedButton(
            onPressed: auth.isLoading ? null : _submitLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: auth.isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Text(
                    'Entrar na Expedição',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
      suffixIcon: suffixIcon,
      fillColor: AppColors.surfaceCard,
      filled: true,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.surfaceCardLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}
