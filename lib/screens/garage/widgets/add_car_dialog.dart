import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io'; // สำหรับ File
import '../../../providers/app_state.dart';

class AddCarDialog extends StatefulWidget {
  final int? carIndex;
  final Map<String, dynamic>? existingCar;

  const AddCarDialog({super.key, this.carIndex, this.existingCar});

  @override
  State<AddCarDialog> createState() => _AddCarDialogState();
}

class _AddCarDialogState extends State<AddCarDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _plateController = TextEditingController();
  final _yearController = TextEditingController();
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.existingCar != null) {
      _nameController.text = widget.existingCar!['name'] ?? '';
      _plateController.text = widget.existingCar!['plate'] ?? '';
      _yearController.text = widget.existingCar!['year']?.toString() ?? ''; // รับค่าเป็น String
      // โหลดรูปภาพที่มีอยู่
      final imagePath = widget.existingCar!['imagePath'];
      if (imagePath != null && imagePath.isNotEmpty) {
        // ตรวจสอบว่าไฟล์มีอยู่จริงหรือไม่ ก่อนที่จะสร้าง File object
        if (File(imagePath).existsSync()) {
          _imageFile = File(imagePath);
        } else {
          debugPrint('Warning: Image file not found at $imagePath');
        }
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 80, // ลดคุณภาพรูปภาพเล็กน้อยเพื่อประหยัดพื้นที่
      maxWidth: 800, // กำหนดความกว้างสูงสุด
    );
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.carIndex != null;
    final theme = Theme.of(context); // เข้าถึง Theme เพื่อใช้สีและสไตล์

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(
        isEditing ? 'แก้ไขข้อมูลรถ' : 'เพิ่มรถใหม่', // ปรับข้อความให้ชัดเจนขึ้น
        style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction, // ตรวจสอบทันทีที่ผู้ใช้ป้อน
          child: Column(
            mainAxisSize: MainAxisSize.min, // ให้ Column ใช้พื้นที่เท่าที่จำเป็น
            children: [
              // ส่วนสำหรับเลือกรูปภาพ
              GestureDetector(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (_) => Wrap(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.camera_alt),
                          title: const Text('ถ่ายรูป'),
                          onTap: () {
                            Navigator.pop(context);
                            _pickImage(ImageSource.camera);
                          },
                        ),
                        ListTile(
                          leading: const Icon(Icons.photo_library),
                          title: const Text('เลือกจากคลังภาพ'),
                          onTap: () {
                            Navigator.pop(context);
                            _pickImage(ImageSource.gallery);
                          },
                        ),
                        if (_imageFile != null) // เพิ่มปุ่มลบรูปภาพถ้ามีรูปอยู่
                          ListTile(
                            leading: Icon(Icons.delete_forever, color: theme.colorScheme.error),
                            title: Text('ลบรูปภาพ', style: TextStyle(color: theme.colorScheme.error)),
                            onTap: () {
                              setState(() {
                                _imageFile = null;
                              });
                              Navigator.pop(context);
                            },
                          ),
                      ],
                    ),
                  );
                },
                child: Container(
                  width: 150,
                  height: 150,
                  // เพิ่ม Decoration ให้ดูสวยงามขึ้น
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3), // สีพื้นหลัง
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.5), // สีขอบ
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(12), // ขอบโค้งมน
                  ),
                  child: _imageFile != null
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(11), // ให้เล็กกว่า Container เล็กน้อย
                    child: Image.file(
                      _imageFile!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        // จัดการกรณีที่รูปภาพโหลดไม่ได้ (เช่น ไฟล์ถูกลบไปแล้ว)
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.broken_image, size: 40, color: theme.colorScheme.error),
                              const SizedBox(height: 8),
                              Text('รูปภาพเสีย', style: TextStyle(color: theme.colorScheme.error)),
                            ],
                          ),
                        );
                      },
                    ),
                  )
                      : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.camera_alt,
                          size: 50, color: theme.colorScheme.primary.withValues(alpha: 0.7)), // ไอคอนใหญ่ขึ้น ใช้สี Theme
                      const SizedBox(height: 8),
                      Text('เพิ่มรูปภาพรถ',
                          style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.7))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24), // เพิ่มระยะห่าง

              // TextFormField สำหรับชื่อรถ
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'ชื่อรถ',
                  hintText: 'เช่น Honda Civic',
                  border: const OutlineInputBorder(), // เพิ่มขอบ
                  prefixIcon: const Icon(Icons.directions_car), // เพิ่มไอคอน
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                validator: (v) =>
                v == null || v.trim().isEmpty ? 'กรุณาใส่ชื่อรถ' : null, // trim() เพื่อไม่ให้นับช่องว่าง
              ),
              const SizedBox(height: 16),

              // TextFormField สำหรับเลขทะเบียน
              TextFormField(
                controller: _plateController,
                decoration: InputDecoration(
                  labelText: 'เลขทะเบียน',
                  hintText: 'เช่น กข 1234',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.credit_card),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                validator: (v) =>
                v == null || v.trim().isEmpty ? 'กรุณาใส่เลขทะเบียน' : null,
              ),
              const SizedBox(height: 16),

              // TextFormField สำหรับปีรถ
              TextFormField(
                controller: _yearController,
                decoration: InputDecoration(
                  labelText: 'ปีรถ',
                  hintText: 'เช่น 2020',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.calendar_today),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'กรุณาใส่ปีรถ';
                  }
                  final year = int.tryParse(v);
                  if (year == null || year < 1900 || year > DateTime.now().year + 1) { // ตรวจสอบช่วงปีที่สมเหตุสมผล
                    return 'กรุณาใส่ปีที่ถูกต้อง (เช่น 2020)';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.all(16.0),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.onSurface,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('ยกเลิก'),
        ),
        FilledButton( // ใช้ FilledButton สำหรับปุ่มหลัก
          onPressed: () async {
            if (_formKey.currentState!.validate()) {
              String? imagePath;
              if (_imageFile != null) {
                imagePath = _imageFile!.path;
              } else if (isEditing && widget.existingCar != null) {
                // ถ้าแก้ไขและไม่มีการเลือกรูปใหม่ แต่มีรูปเดิมอยู่
                imagePath = widget.existingCar!['imagePath'];
              } else {
                imagePath = null;
              }

              final car = {
                'name': _nameController.text.trim(), // trim() ก่อนบันทึก
                'plate': _plateController.text.trim(),
                'year': _yearController.text.trim(),
                'imagePath': imagePath,
              };
              final appState = context.read<AppState>();

              if (isEditing) {
                await appState.updateCar(widget.carIndex!, car);
              } else {
                await appState.addCar(car);
              }
              if (context.mounted) {
                Navigator.pop(context);
              }
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(isEditing ? 'อัปเดต' : 'บันทึก'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _plateController.dispose();
    _yearController.dispose();
    super.dispose();
  }
}
