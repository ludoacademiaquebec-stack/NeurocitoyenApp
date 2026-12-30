import 'package:flutter/material.dart';
import '../../core/app_theme_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _C {
  static Color get ivoire => AppThemeService.instance.ivoire;
}

class Pdf_C {
  static const ivoire = PdfColor.fromInt(0xFF14201C);
}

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
  String _ville = '';
  String _pays = '';
  String _parrainNom = '';
  String _parrainCode = '';
  String _parrainPays = '';
  String _parrainRole = '';
  bool _loading = true;
  static const nuit = Color(0xFF0B2B2F);
  static const nuit2 = Color(0xFF0E3A3D);
  static const or = Color(0xFFE0A82E);
  static const orClair = Color(0xFFF0BD4A);
  static const vert = Color(0xFF4CAF7D);

  @override
  void initState() { super.initState(); _photoUrl = widget.certificat['photo_url']; _loadProfil(); }

  String _debug = '';
  Future<void> _loadProfil() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = Supabase.instance.client.auth.currentUser?.id
        ?? widget.certificat['user_id']
        ?? prefs.getString('user_id');
      final codePrefs = prefs.getString('code_parrain') ?? prefs.getString('mon_code_cooptation') ?? '';
      _ville = prefs.getString('biic_ville') ?? '';
      _pays = prefs.getString('biic_pays') ?? '';
      _parrainNom = prefs.getString('biic_parrain_nom') ?? '';
      _parrainCode = prefs.getString('biic_parrain_code') ?? '';
      _parrainPays = prefs.getString('biic_parrain_pays') ?? '';
      _parrainRole = prefs.getString('biic_parrain_role_code') ?? '';
      Map<String, dynamic>? prof;
      if (uid != null) {
        prof = await Supabase.instance.client.from('users').select('nom, prenoms, mon_code_cooptation, code_parrain').eq('id', uid).maybeSingle();
      }
      if (prof == null && codePrefs.isNotEmpty) {
        prof = await Supabase.instance.client.from('users').select('nom, prenoms, mon_code_cooptation, code_parrain').eq('mon_code_cooptation', codePrefs).maybeSingle();
      }
      if (prof != null) {
        _nom = '${prof['prenoms'] ?? ''} ${(prof['nom'] ?? '').toString().toUpperCase()}'.trim();
        _code = (prof['mon_code_cooptation'] ?? prof['code_parrain'] ?? codePrefs).toString();
      } else {
        _debug = 'uid=$uid codePrefs=$codePrefs prof=null';
      }
    } catch (e) {
      _debug = 'ERREUR _loadProfil: $e';
    }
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
    final villePdf = _ville.isNotEmpty ? _ville : '________';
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
            pw.Text('Attestation accomplissement du Mur Invisible', style: pw.TextStyle(fontSize: 13, color: Pdf_C.ivoire)),
            pw.SizedBox(height: 16),
            pw.Text('Décerné à', style: pw.TextStyle(fontSize: 11, color: Pdf_C.ivoire)),
            pw.Text(_nom.isEmpty ? 'Neurocitoyen' : _nom, style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold, color: const PdfColor.fromInt(0xFFE0A82E))),
            pw.SizedBox(height: 8),
            pw.Text('Code de parrainage : $_code', style: pw.TextStyle(fontSize: 12, color: Pdf_C.ivoire)),
            if (_parrainNom.isNotEmpty) pw.Padding(
              padding: const pw.EdgeInsets.only(top: 8),
              child: pw.Text('Parrainé par : $_parrainNom${_parrainPays.isNotEmpty ? ' — $_parrainPays' : ''}${_parrainCode.isNotEmpty ? ' — N : $_parrainCode' : ''}${_parrainRole.isNotEmpty ? ' — $_parrainRole' : ''}', style: pw.TextStyle(fontSize: 12, color: Pdf_C.ivoire)),
            ),
            pw.SizedBox(height: 12),
            pw.Text('Grade : NEUROCITOYEN CERTIFIE - Agoranome, Delegue de Cite', style: pw.TextStyle(fontSize: 12, color: Pdf_C.ivoire)),
            pw.SizedBox(height: 12),
            pw.Text('Fait à $villePdf, le $dateShort — N : $numero', style: pw.TextStyle(fontSize: 11, color: Pdf_C.ivoire)),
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
    final villeAffichee = _ville.isNotEmpty ? _ville : '________';
    const sceaux = [
      ['1', 'Se voir autrement', 'Lucide'],
      ['2', 'Briser ce qui bloque', 'Libre'],
      ['3', 'Changer de reflexes', 'Souple'],
      ['4', 'Passer a l action', 'Souverain'],
      ['5', 'Entrainer les autres', 'Bienveillant'],
    ];
    return Scaffold(
      backgroundColor: nuit,
      appBar: AppBar(title: const Text('Mon Certificat'), backgroundColor: nuit),
      body: _loading ? const Center(child: CircularProgressIndicator(color: or)) : SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width > 1000 ? (MediaQuery.of(context).size.width - 900) / 2 : 16, vertical: 16),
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
                    const Text('LIGUE PANAFRICAINE DE LA NEUROCITOYENNETE', textAlign: TextAlign.center, style:TextStyle(color: or, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.2)),
                    const SizedBox(height: 6),
                    Text('Libérer l’esprit, bâtir le collectif, faire durer le commun.', style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontStyle: FontStyle.italic, fontSize: 12)),
                    const SizedBox(height: 16),
                    const Text('CERTIFICAT OFFICIEL', style: TextStyle(color: or, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    Text('Attestation accomplissement du Mur Invisible', style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 12)),
                    const SizedBox(height: 16),
                    Text('Décerné à', style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 12)),
                    Text(_nom.isEmpty ? 'Neurocitoyen' : _nom, textAlign: TextAlign.center, style: const TextStyle(color: orClair, fontSize: 30, fontWeight: FontWeight.w900)),
                    Text(_debug, style: const TextStyle(color: Colors.redAccent, fontSize: 10)),
                    const SizedBox(height: 8),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(border: Border.all(color: or, width: 1.2), borderRadius: BorderRadius.circular(8)), child: Text('Code de parrainage : $_code', style: TextStyle(color: _C.ivoire, fontWeight: FontWeight.bold, fontSize: 12))),
                    if (_parrainNom.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: _C.ivoire.withOpacity(0.05), border: Border.all(color: or), borderRadius: BorderRadius.circular(12)), child: Column(children: [
                        const Text('PARRAINÉ PAR', style: TextStyle(color: or, fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 11)),
                        const SizedBox(height: 4),
                        Text(_parrainNom, textAlign: TextAlign.center, style: TextStyle(color: _C.ivoire, fontWeight: FontWeight.bold, fontSize: 14)),
                        if (_parrainCode.isNotEmpty) Text('N : $_parrainCode', style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 11)),
                        if (_parrainPays.isNotEmpty || _parrainRole.isNotEmpty) Text([if (_parrainPays.isNotEmpty) _parrainPays, if (_parrainRole.isNotEmpty) _parrainRole].join(' — '), textAlign: TextAlign.center, style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 11)),
                      ])),
                    ],
                    const SizedBox(height: 14),
                    GestureDetector(onTap: _changerPhoto, child: Container(width: 110, height: 110, decoration:BoxDecoration(shape: BoxShape.circle, border: Border.all(color: or, width: 2), image: _photoUrl != null ? DecorationImage(image: NetworkImage(_photoUrl!), fit: BoxFit.cover) : null), child: _photoUrl == null ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo, color: _C.ivoire.withOpacity(0.70)), Text('Ajouter ma photo', textAlign: TextAlign.center, style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 10))]) : null)),
                    const SizedBox(height: 16),
                    Text('Au nom de la Ligue Panafricaine de la Neurocitoyennete, et sous le sceau de la Charte des 89 Articles, il est ici atteste que ce Neurocitoyen a franchi Le Mur Invisible - chemin de cinq modules qui transforme un individu en Neurocitoyen eclaire, souverain et responsable. Chaque neurocitoyen certifie libere un potentiel collectif.', textAlign: TextAlign.center, style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 12, height: 1.5)),
                    const SizedBox(height: 16),
                    const Text('LES CINQ SCEAUX VALIDES', style: TextStyle(color: or, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                    const SizedBox(height: 8),
                    ...sceaux.map((s) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [CircleAvatar(radius: 13, backgroundColor: or, child: Text(s[0], style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11))), const SizedBox(width: 10), Expanded(child: Text(s[1], style:TextStyle(color: _C.ivoire))), const Icon(Icons.check_circle, color: vert, size: 18), const SizedBox(width: 6), Text(s[2], style: const TextStyle(color: orClair, fontWeight: FontWeight.bold))]))),
                    const SizedBox(height: 16),
                    Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: _C.ivoire.withOpacity(0.06), border: Border.all(color: or), borderRadius: BorderRadius.circular(12)), child: Column(children: [Text('NEUROCITOYEN CERTIFIE', style: TextStyle(color: or, fontWeight: FontWeight.w900, fontSize: 16)), Text('Agoranome - Delegue de Cite', style: TextStyle(color: _C.ivoire)), SizedBox(height: 4), Text('Droits acquis : eligibilite aux missions de la Ligue, acces a l Institut de la Neurocitoyennete et a l Ecole de l Entrepreneuriat Collectif pour AFRIKA COOP.', textAlign: TextAlign.center, style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 11))])),
                    const SizedBox(height: 16),
                    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: _C.ivoire.withOpacity(0.05), borderRadius: BorderRadius.circular(12)), child: Text('Serment : Je declare que mon esprit est ma premiere frontiere, et sa liberte mon premier devoir. Je refuse la violence, la manipulation et la servitude. Je m engage a transmettre ce que j ai recu, a eclairer sans eblouir, a batir sans dominer.', style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontStyle: FontStyle.italic, fontSize: 11, height: 1.5))),
                    const SizedBox(height: 16),
                    Row(children: [Expanded(child: Column(children: [Text('Fait a $villeAffichee, le $dateShort', style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 11)), const SizedBox(height: 12), Text('Le President de la Ligue', style: TextStyle(color: _C.ivoire, fontSize: 11)), const Text('_______________', style: TextStyle(color: or))])), Expanded(child: Column(children: [Text('N : $numero', style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontSize: 11)), const SizedBox(height: 12), Text('Le Didascale Formateur', style: TextStyle(color: _C.ivoire, fontSize: 11)), const Text('_______________', style: TextStyle(color: or))]))]),
                    const SizedBox(height: 16),
                    if (_code.isNotEmpty) QrImageView(data: 'https://neurocitoyenapp.vercel.app/verifier/$_code', size: 120, backgroundColor: _C.ivoire),
                    const SizedBox(height: 8),
                    const Text('LIGUE PANAFRICAINE DE LA NEUROCITOYENNETE', style: TextStyle(color: or, fontWeight: FontWeight.bold, fontSize: 11)),
                    Text('Un esprit libre dans un corps digne, dans une cite juste.', style: TextStyle(color: _C.ivoire.withOpacity(0.70), fontStyle: FontStyle.italic, fontSize: 11)),
                    Text('Charte des 89 Articles - AFRIKA COOP - 3 Fonds Citoyens', style: TextStyle(color: _C.ivoire.withOpacity(0.54), fontSize: 10)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(onPressed: _changerPhoto, icon: const Icon(Icons.photo_camera), label: const Text('Ajouter / Changer ma photo')),
            const SizedBox(height: 8),
            ElevatedButton.icon(onPressed: _telechargerPdf, icon: const Icon(Icons.picture_as_pdf), label: const Text('Telecharger / Imprimer PDF'), style: ElevatedButton.styleFrom(backgroundColor: or, foregroundColor: Colors.black)),
          ],
        ),
      ),
    );
  }
}
