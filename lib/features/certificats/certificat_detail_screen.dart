import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CertificatDetailScreen extends StatefulWidget {
  final Map<String, dynamic> certificat;
  const CertificatDetailScreen({super.key, required this.certificat});
  @override
  State<CertificatDetailScreen> createState() => _CertificatDetailScreenState();
}

class _CertificatDetailScreenState extends State<CertificatDetailScreen> {
  String? _photoUrl;
  String _nom = '';
  String _code = '';
  bool _loading = true;

  static const nuit = Color(0xFF0B2B2F);
  static const nuit2 = Color(0xFF0E3A3D);
  static const or = Color(0xFFE0A82E);
  static const orClair = Color(0xFFF0BD4A);
  static const vert = Color(0xFF4CAF7D);

  @override
  void initState() { super.initState(); _photoUrl = widget.certificat['photo_url']; _loadProfil(); }

  Future<void> _loadProfil() async {
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id ?? widget.certificat['user_id'];
      if (uid != null) {
        final p = await Supabase.instance.client.from('profiles').select('nom, prenoms, mon_code_cooptation, code_parrain').eq('id', uid).maybeSingle();
        if (p != null) {
          _nom = '${p['prenoms'] ?? ''} ${p['nom'] ?? ''}'.trim();
          _code = (p['mon_code_cooptation'] ?? p['code_parrain'] ?? '').toString();
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _changerPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    final uid = Supabase.instance.client.auth.currentUser?.id ?? '';
    final path = '$uid/${widget.certificat['id']}.jpg';
    await Supabase.instance.client.storage.from('certificats').uploadBinary(path, bytes, fileOptions: const FileOptions(upsert: true));
    final url = Supabase.instance.client.storage.from('certificats').getPublicUrl(path);
    await Supabase.instance.client.from('certificats').update({'photo_url': url}).eq('id', widget.certificat['id']);
    setState(() => _photoUrl = url);
  }

  Future<void> _telechargerPdf() async {
    final doc = pw.Document();
    final numero = widget.certificat['numero_certificat'] ?? '';
    final date = (widget.certificat['date_emission'] ?? '').toString();
    final dateShort = date.length >= 10 ? date.substring(0, 10) : date;
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (ctx) => pw.Container(
        color: const PdfColor.fromInt(0xFF0B2B2F),
        padding: const pw.EdgeInsets.all(24),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text('CERTIFICAT OFFICIEL', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFFE0A82E))),
            pw.SizedBox(height: 8),
            pw.Text('Attestation d\'accomplissement du Mur Invisible', style: const pw.TextStyle(fontSize: 13, color: PdfColors.white)),
            pw.SizedBox(height: 16),
            pw.Text('Décerné à', style: const pw.TextStyle(fontSize: 11, color: PdfColors.white)),
            pw.Text(_nom.isEmpty ? 'Neurocitoyen' : _nom, style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFFE0A82E))),
            pw.SizedBox(height: 8),
            pw.Text('Code de parrainage : $_code', style: const pw.TextStyle(fontSize: 12, color: PdfColors.white)),
            pw.SizedBox(height: 12),
            pw.Text('Grade : NEUROCITOYEN CERTIFIÉ - Agoranome, Délégué de Cité', style: const pw.TextStyle(fontSize: 12, color: PdfColors.white)),
            pw.SizedBox(height: 12),
            pw.Text('N° de certificat : $numero  |  Fait le $dateShort  |  Vérification : neurocitoyenapp.vercel.app/verifier/$_code', style: const pw.TextStyle(fontSize: 10, color: PdfColors.white)),
          ],
        ),
      ),
    ));
    await Printing.sharePdf(bytes: await doc.save(), filename: '$numero.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final numero = widget.certificat['numero_certificat'] ?? '';
    final date = (widget.certificat['date_emission'] ?? '').toString();
    final dateShort = date.length >= 10 ? date.substring(0, 10) : date;
    const sceaux = [
      ['1', 'Se voir autrement', 'Lucide'],
      ['2', 'Briser ce qui bloque', 'Libre'],
      ['3', 'Changer de réflexes', 'Souple'],
      ['4', 'Passer à l\'action', 'Souverain'],
      ['5', 'Entraîner les autres', 'Bienveillant'],
    ];
    return Scaffold(
      backgroundColor: nuit,
      appBar: AppBar(title: const Text('Mon Certificat'), backgroundColor: nuit),
      body: _loading ? const Center(child: CircularProgressIndicator(color: or)) : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(border: Border.all(color: or, width: 2), borderRadius: BorderRadius.circular(20)),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: nuit2, border: Border.all(color: orClair, width: 1), borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    Image.asset('assets/logo_ligue.jpg', height: 70),
                    const SizedBox(height: 8),
                    const Text('LIGUE PANAFRICAINE DE LA NEUROCITOYENNETÉ', textAlign: TextAlign.center, style: TextStyle(color: or, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.2)),
                    const SizedBox(height: 6),
                    const Text('« Le cerveau est la première patrie. »', style: TextStyle(color: Colors.white70, fontStyle: FontStyle.italic, fontSize: 12)),
                    const Text('— Devise de la Ligue', style: TextStyle(color: Colors.white54, fontSize: 10)),
                    const SizedBox(height: 16),
                    const Text('CERTIFICAT OFFICIEL', style: TextStyle(color: or, fontFamily: 'Georgia', fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    const Text('Attestation d\'accomplissement du Mur Invisible', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 16),
                    const Text('Décerné à', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text(_nom.isEmpty ? 'Neurocitoyen' : _nom, textAlign: TextAlign.center, style: const TextStyle(color: orClair, fontFamily: 'Georgia', fontSize: 30, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(border: Border.all(color: or, width: 1.2), borderRadius: BorderRadius.circular(8)), child: Text('Code de parrainage : $_code', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                    const SizedBox(height: 14),
                    GestureDetector(onTap: _changerPhoto, child: Container(width: 110, height: 110, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: or, width: 2), image: _photoUrl != null ? DecorationImage(image: NetworkImage(_photoUrl!), fit: BoxFit.cover) : null), child: _photoUrl == null ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo, color: Colors.white70), Text('Ajouter ma photo', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 10))]) : null)),
                    const SizedBox(height: 16),
                    const Text('Au nom de la Ligue Panafricaine de la Neurocitoyenneté, et sous le sceau de la Charte des 89 Articles, il est ici attesté que ce Neurocitoyen a franchi Le Mur Invisible — ce chemin initiatique de cinq modules qui transforme un individu en Neurocitoyen éclairé, souverain et responsable.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5)),
                    const SizedBox(height: 16),
                    const Text('LES CINQ SCEAUX VALIDÉS', style: TextStyle(color: or, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                    const SizedBox(height: 8),
                    ...sceaux.map((s) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [CircleAvatar(radius: 13, backgroundColor: or, child: Text(s[0], style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11))), const SizedBox(width: 10), Expanded(child: Text(s[1], style: const TextStyle(color: Colors.white))), const Icon(Icons.check_circle, color: vert, size: 18), const SizedBox(width: 6), Text(s[2], style: const TextStyle(color: orClair, fontWeight: FontWeight.bold))]))),
                    const SizedBox(height: 16),
                    Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), border: Border.all(color: or), borderRadius: BorderRadius.circular(12)), child: const Column(children: [Text('🎖 NEUROCITOYEN CERTIFIÉ', style: TextStyle(color: or, fontWeight: FontWeight.w900, fontSize: 16)), Text('Agoranome · Délégué de Cité', style: TextStyle(color: Colors.white)), SizedBox(height: 4), Text('Droits acquis : éligibilité aux missions de la Ligue, accès à l\'Institut de la Neurocitoyenneté et à l\'École de l\'Entrepreneuriat Collectif pour AFRIKA COOP.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 11))])),
                    const SizedBox(height: 16),
                    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)), child: Text('Serment\n« Je, $_nom, déclare : que mon esprit est ma première frontière, et sa liberté mon premier devoir. Que je refuse la violence, la manipulation et la servitude sous toutes leurs formes. Que je m\'engage à transmettre ce que j\'ai reçu, à éclairer sans éblouir, à bâtir sans dominer. Que je porterai la Neurocitoyenneté comme une flamme — non pour éclairer ma seule route, mais pour éclairer celle des autres. »', style: const TextStyle(color: Colors.white70, fontStyle: FontStyle.italic, fontSize: 11, height: 1.5))),
                    const SizedBox(height: 16),
                    Row(children: [Expanded(child: Column(children: [Text('Fait à ________, le $dateShort', style: const TextStyle(color: Colors.white70, fontSize: 11)), const SizedBox(height: 12), const Text('✍ Le Président de la Ligue', style: TextStyle(color: Colors.white, fontSize: 11)), const Text('_______________', style: TextStyle(color: or))])), Expanded(child: Column(children: [Text('N° : $numero', style: const TextStyle(color: Colors.white70, fontSize: 11)), const SizedBox(height: 12), const Text('✍ Le Didascale Formateur', style: TextStyle(color: Colors.white, fontSize: 11)), const Text('_______________', style: TextStyle(color: or))]))]),
                    const SizedBox(height: 16),
                    if (_code.isNotEmpty) QrImageView(data: 'https://neurocitoyenapp.vercel.app/verifier/$_code', size: 120, backgroundColor: Colors.white),
                    const SizedBox(height: 8),
                    const Text('LIGUE PANAFRICAINE DE LA NEUROCITOYENNETÉ', style: TextStyle(color: or, fontWeight: FontWeight.bold, fontSize: 11)),
                    const Text('« Un esprit libre dans un corps digne, dans une cité juste. »', style: TextStyle(color: Colors.white70, fontStyle: FontStyle.italic, fontSize: 11)),
                    Text('Vérification d\'authenticité : neurocitoyenapp.vercel.app/verifier/$_code', style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    const Text('Charte des 89 Articles · Modèle Économique 295M · 3 Fonds Citoyens', style: TextStyle(color: Colors.white54, fontSize: 10)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(onPressed: _changerPhoto, icon: const Icon(Icons.photo_camera), label: const Text('Ajouter / Changer ma photo')),
            const SizedBox(height: 8),
            ElevatedButton.icon(onPressed: _telechargerPdf, icon: const Icon(Icons.picture_as_pdf), label: const Text('Télécharger / Imprimer PDF'), style: ElevatedButton.styleFrom(backgroundColor: or, foregroundColor: Colors.black)),
          ],
        ),
      ),
    );
  }
}
