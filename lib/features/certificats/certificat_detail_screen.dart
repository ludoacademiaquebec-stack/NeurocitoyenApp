import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CertificatDetailScreen extends StatefulWidget {
  final Map<String, dynamic> certificat;
  const CertificatDetailScreen({super.key, required this.certificat});
  @override
  State<CertificatDetailScreen> createState() => _CertificatDetailScreenState();
}

class _CertificatDetailScreenState extends State<CertificatDetailScreen> {
  String? _photoUrl;
  @override
  void initState() { super.initState(); _photoUrl = widget.certificat['photo_url']; }

  Future<void> _changerPhoto() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    final userId = Supabase.instance.client.auth.currentUser?.id ?? '';
    final path = '$userId/${widget.certificat['id']}.jpg';
    await Supabase.instance.client.storage.from('certificats').uploadBinary(path, bytes, fileOptions: const FileOptions(upsert: true));
    final url = Supabase.instance.client.storage.from('certificats').getPublicUrl(path);
    await Supabase.instance.client.from('certificats').update({'photo_url': url}).eq('id', widget.certificat['id']);
    setState(() => _photoUrl = url);
  }

  Future<void> _telechargerPdf() async {
    final doc = pw.Document();
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (ctx) => pw.Center(
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            pw.Text('LIGUE PANAFRICAINE DE LA NEUROCITOYENNETE', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 20),
            pw.Text('Certificat de Neurocitoyenneté', style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Text('Les 5 premiers modules du Parcours Neurocitoyen', style: const pw.TextStyle(fontSize: 16)),
            pw.SizedBox(height: 12),
            pw.Text(widget.certificat['numero_certificat'] ?? '', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Text('Délivré le ${(widget.certificat['date_emission'] ?? '').toString().substring(0, 10)}', style: const pw.TextStyle(fontSize: 12)),
            pw.SizedBox(height: 16),
            pw.Text('Étapes 6 et 7 - École de l\'Entrepreneuriat Collectif', style: const pw.TextStyle(fontSize: 12)),
            pw.Text('Formation qui donne accès à AFRIKA COOP et se poursuit même dans AFRIKA COOP', style: const pw.TextStyle(fontSize: 11)),
          ],
        ),
      ),
    ));
    await Printing.sharePdf(bytes: await doc.save(), filename: '${widget.certificat['numero_certificat']}.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final numero = widget.certificat['numero_certificat'] ?? '';
    final date = (widget.certificat['date_emission'] ?? '').toString();
    final dateShort = date.length >= 10 ? date.substring(0, 10) : date;
    return Scaffold(
      backgroundColor: const Color(0xFF0B2B2F),
      appBar: AppBar(title: const Text('Mon Certificat'), backgroundColor: const Color(0xFF0B2B2F)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE0A82E), width: 3)),
              child: Column(
                children: [
                  Image.asset('assets/logo_ligue.jpg', height: 80),
                  const SizedBox(height: 12),
                  const Text('LIGUE PANAFRICAINE DE LA NEUROCITOYENNETÉ', textAlign: TextAlign.center, style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 16),
                  const Text('Certificat de Neurocitoyenneté', textAlign: TextAlign.center, style: TextStyle(color: Colors.black, fontFamily: 'Georgia', fontSize: 26, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  const Text('Les 5 premiers modules du Parcours Neurocitoyen', textAlign: TextAlign.center, style: TextStyle(color: Colors.black87)),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _changerPhoto,
                    child: Container(
                      width: 110, height: 110,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFE0A82E), width: 2), image: _photoUrl != null ? DecorationImage(image: NetworkImage(_photoUrl!), fit: BoxFit.cover) : null),
                      child: _photoUrl == null ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo, color: Colors.black54), Text('Ajouter ma photo', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 10))]) : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(numero, style: const TextStyle(color: Color(0xFF8B6914), fontFamily: 'monospace', fontWeight: FontWeight.bold)),
                  Text('Délivré le $dateShort', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                  const SizedBox(height: 12),
                  const Text('Étapes 6 et 7 - École de l\'Entrepreneuriat Collectif', textAlign: TextAlign.center, style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12)),
                  const Text('Formation qui donne accès à AFRIKA COOP et se poursuit même dans AFRIKA COOP', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(onPressed: _changerPhoto, icon: const Icon(Icons.photo_camera), label: const Text('Ajouter / Changer ma photo')),
            const SizedBox(height: 8),
            ElevatedButton.icon(onPressed: _telechargerPdf, icon: const Icon(Icons.picture_as_pdf), label: const Text('Télécharger / Imprimer PDF'), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE0A82E), foregroundColor: Colors.black)),
          ],
        ),
      ),
    );
  }
}
