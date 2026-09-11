import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../services/gamification_service.dart';
import '../../services/location_service.dart';
import '../../services/photo_service.dart';

class TakePhotoScreen extends StatefulWidget {
  final XFile? initialImage;

  const TakePhotoScreen({super.key, this.initialImage});

  @override
  State<TakePhotoScreen> createState() => _TakePhotoScreenState();
}

class _TakePhotoScreenState extends State<TakePhotoScreen> {
  XFile? _imageFile;
  final TextEditingController _locationNameController =
      TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialImage != null) {
      _imageFile = widget.initialImage;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _captureNewPhoto();
      });
    }
  }

  @override
  void dispose() {
    _locationNameController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _captureNewPhoto() async {
    final photoService = Provider.of<PhotoService>(context, listen: false);
    final file = await photoService.captureFromCamera();
    if (file != null) {
      setState(() {
        _imageFile = file;
      });
    } else if (_imageFile == null) {
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _savePhoto() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nenhuma foto capturada.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final locationService =
          Provider.of<LocationService>(context, listen: false);
      final photoService = Provider.of<PhotoService>(context, listen: false);
      final gamification =
          Provider.of<GamificationService>(context, listen: false);

      final currentPos = locationService.currentLocation;

      final saved = await photoService.saveDiscoveryPhoto(
        imageFile: _imageFile!,
        locationName: _locationNameController.text,
        comment: _commentController.text,
        latitude: currentPos.latitude,
        longitude: currentPos.longitude,
      );

      if (saved != null) {
        // Recompensa de XP por explorar e fotografar
        gamification.addManualXp(
          50,
          reason: 'Foto da descoberta "${saved.locationName}"',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.secondary,
              content: Row(
                children: [
                  const Text('📸', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Descoberta "${saved.locationName}" salva no diário! (+50 XP)',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(seconds: 3),
            ),
          );
          Navigator.of(context).pop(true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível salvar a foto. Tente novamente.'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationService = Provider.of<LocationService>(context);
    final pos = locationService.currentLocation;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Nova Descoberta 📸'),
        backgroundColor:
            isDark ? AppColors.surfaceCard : AppColors.primary,
        foregroundColor: isDark ? Colors.white : Colors.black,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Tirar outra foto',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _isSaving ? null : _captureNewPhoto,
          ),
        ],
      ),
      body: _imageFile == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Preview da Foto
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Container(
                            height: 280,
                            width: double.infinity,
                            color: Colors.black26,
                            child: Image.file(
                              File(_imageFile!.path),
                              fit: BoxFit.cover,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: ElevatedButton.icon(
                              onPressed: _captureNewPhoto,
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    Colors.black.withOpacity(0.65),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.camera_alt_rounded,
                                  size: 16),
                              label: const Text('Tirar Outra',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Card de Localização Geotagged em Tempo Real
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.surfaceCard
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.3),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Coordenadas Marcadas (GPS)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? AppColors.textSecondary
                                        : Colors.grey.shade700,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              '+50 XP',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.orangeAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Campo: Nome do Local
                    TextFormField(
                      controller: _locationNameController,
                      decoration: InputDecoration(
                        labelText: 'Nome do Local / Ponto de Descoberta *',
                        hintText: 'Ex: Mirante da Serra, Praça das Flores...',
                        prefixIcon: const Icon(Icons.place_rounded,
                            color: AppColors.primary),
                        filled: true,
                        fillColor: isDark
                            ? AppColors.surfaceCard
                            : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Por favor, dê um nome para este local.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 14),

                    // Campo: Comentário / Memória
                    TextFormField(
                      controller: _commentController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Comentário ou Memória (opcional)',
                        hintText:
                            'Conte o que achou deste lugar, quem estava com você...',
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 40),
                          child: Icon(Icons.comment_rounded,
                              color: AppColors.primary),
                        ),
                        filled: true,
                        fillColor: isDark
                            ? AppColors.surfaceCard
                            : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Botão Salvar
                    ElevatedButton(
                      onPressed: _isSaving ? null : _savePhoto,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF0F172A),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 3,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Color(0xFF0F172A),
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle_rounded, size: 22),
                                SizedBox(width: 8),
                                Text(
                                  'Salvar Descoberta no Diário',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

