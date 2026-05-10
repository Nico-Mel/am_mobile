import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../services/api_service.dart';

class CrearAuxilioScreen extends StatefulWidget {
  const CrearAuxilioScreen({super.key});

  @override
  State<CrearAuxilioScreen> createState() => _CrearAuxilioScreenState();
}

class _CrearAuxilioScreenState extends State<CrearAuxilioScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = ApiService();
  final _descripcionController = TextEditingController();
  final _latitudController = TextEditingController();
  final _longitudController = TextEditingController();
  final _picker = ImagePicker();
  final stt.SpeechToText _speechToText = stt.SpeechToText();

  File? _selectedImage;
  bool _loading = false;
  bool _isListening = false;
  bool _gettingLocation = false;

  @override
  void initState() {
    super.initState();
    _setCurrentLocation();
  }

  @override
  void dispose() {
    _speechToText.stop();
    _descripcionController.dispose();
    _latitudController.dispose();
    _longitudController.dispose();
    super.dispose();
  }

  Future<void> _setCurrentLocation() async {
    setState(() {
      _gettingLocation = true;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Activa la ubicacion del dispositivo');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Permiso de ubicacion denegado');
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _latitudController.text = position.latitude.toStringAsFixed(6);
      _longitudController.text = position.longitude.toStringAsFixed(6);
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _gettingLocation = false;
        });
      }
    }
  }

  Future<void> _startListening() async {
    if (_isListening) {
      return;
    }
    final available = await _speechToText.initialize();
    if (!available) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFDC2626),
          content: Text('No se pudo iniciar el microfono'),
        ),
      );
      return;
    }

    setState(() {
      _isListening = true;
    });

    await _speechToText.listen(
      localeId: 'es_BO',
      onResult: (result) {
        final spoken = result.recognizedWords.trim();
        if (spoken.isNotEmpty) {
          _descripcionController.text = spoken;
          _descripcionController.selection = TextSelection.fromPosition(
            TextPosition(offset: _descripcionController.text.length),
          );
        }
      },
    );
  }

  Future<void> _stopListening() async {
    if (!_isListening) {
      return;
    }
    await _speechToText.stop();
    if (mounted) {
      setState(() {
        _isListening = false;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 75);
    if (picked == null) {
      return;
    }
    setState(() {
      _selectedImage = File(picked.path);
    });
  }

  Future<void> _openPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Tomar foto'),
                onTap: () async {
                  Navigator.pop(context);
                  await _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Elegir de galeria'),
                onTap: () async {
                  Navigator.pop(context);
                  await _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final lat = double.tryParse(_latitudController.text.trim());
    final lng = double.tryParse(_longitudController.text.trim());
    if (lat == null || lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFDC2626),
          content: Text('Latitud y longitud deben ser valores validos'),
        ),
      );
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      await _apiService.crearPedidoAuxilio(
        latitud: lat,
        longitud: lng,
        descripcionText: _descripcionController.text.trim(),
        imageFile: _selectedImage,
      );

      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF15803D),
          content: Text('Solicitud de auxilio enviada correctamente'),
        ),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F3A5F),
        foregroundColor: Colors.white,
        title: const Text('Pedir Auxilio'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.08),
                  blurRadius: 16,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Text(
                    'Formulario de Pedido de Auxilio',
                    style: TextStyle(
                      color: Color(0xFF1F3A5F),
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Completa los datos y envia tu solicitud.',
                    style: TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Descripcion',
                    style: TextStyle(
                      color: Color(0xFF374151),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _descripcionController,
                    minLines: 3,
                    maxLines: 4,
                    decoration: InputDecoration(
                      suffixIcon: GestureDetector(
                        onTap: () async {
                          if (_isListening) {
                            await _stopListening();
                          } else {
                            await _startListening();
                          }
                        },
                        onLongPressStart: (_) => _startListening(),
                        onLongPressEnd: (_) => _stopListening(),
                        child: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color: const Color(0xFF1F3A5F),
                        ),
                      ),
                    ),
                    validator: (value) {
                      final txt = value?.trim() ?? '';
                      if (txt.isEmpty && _selectedImage == null) {
                        return 'Ingresa una descripcion o sube una imagen';
                      }
                      if (txt.isNotEmpty && txt.length < 10) {
                        return 'Minimo 10 caracteres';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          controller: _latitudController,
                          enabled: false,
                          decoration: const InputDecoration(
                            labelText: 'Latitud',
                            isDense: true,
                          ),
                          style: const TextStyle(fontSize: 13),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Sin latitud';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _longitudController,
                          enabled: false,
                          decoration: const InputDecoration(
                            labelText: 'Longitud',
                            isDense: true,
                          ),
                          style: const TextStyle(fontSize: 13),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Sin longitud';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  if (_gettingLocation) ...<Widget>[
                    const SizedBox(height: 8),
                    const Text(
                      'Obteniendo ubicacion actual...',
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _openPicker,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text(
                      _selectedImage == null
                          ? 'Seleccionar Foto'
                          : 'Cambiar Foto',
                    ),
                  ),
                  if (_selectedImage != null) ...<Widget>[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        _selectedImage!,
                        height: 170,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1F3A5F),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        _loading
                            ? 'Enviando solicitud...'
                            : 'Enviar Solicitud de Auxilio',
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
