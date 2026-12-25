import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ProfileDetailsScreen extends StatelessWidget {
  final String name, photoUrl, publicId, country, gender, selectedFrame;
  final int visitors, following, followers, vipLevel, sendingLevel, receivingLevel;
  final bool isOwner;

  const ProfileDetailsScreen({
    super.key,
    required this.name,
    required this.photoUrl,
    required this.publicId,
    required this.country,
    required this.gender,
    required this.visitors,
    required this.following,
    required this.followers,
    required this.vipLevel,
    required this.sendingLevel,
    required this.receivingLevel,
    required this.isOwner,
    required this.selectedFrame,
  });

  static const ink = Color(0xFF20242B);
  static const blue = Color(0xFF268FEA);
  static const pink = Color(0xFFE83DAF);

  Future<void> _copyId(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: publicId));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Public ID copied')),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF8F9FC),
    body: CustomScrollView(slivers: [
      SliverToBoxAdapter(child: _hero(context)),
      SliverToBoxAdapter(child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _stats(),
          const SizedBox(height: 20),
          Row(children: [
            const Icon(Icons.workspace_premium, color: Color(0xFFB98A2C), size: 42),
            const SizedBox(width: 12),
            Expanded(child: Text(
              selectedFrame.isEmpty ? 'No profile frame selected' : 'Frame: $selectedFrame',
              style: const TextStyle(color: ink, fontWeight: FontWeight.w700),
            )),
          ]),
          const SizedBox(height: 22),
          _relationship('Brother', blue),
          const SizedBox(height: 22),
          _relationship('Sister', pink),
        ]),
      )),
    ]),
  );

  Widget _hero(BuildContext context) => SizedBox(
    height: 540,
    child: Stack(fit: StackFit.expand, children: [
      Container(decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF111B2C), Color(0xFF574437), Color(0xFF080D17)],
        ),
      )),
      if (photoUrl.isNotEmpty)
        Positioned.fill(child: Opacity(
          opacity: .42,
          child: Image.network(
            photoUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        )),
      const DecoratedBox(decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Color(0xDD000000)],
        ),
      )),
      SafeArea(child: Stack(children: [
        Positioned(left: 5, top: 2, child: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 29),
        )),
        Positioned(right: 10, top: 8, child: IconButton(
          onPressed: () => _copyId(context),
          icon: const Icon(Icons.copy, color: Colors.white),
        )),
        Positioned(top: 28, left: 0, right: 0, child: Center(child: Container(
          width: 250,
          height: 250,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white70, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 24)],
          ),
          child: ClipOval(child: photoUrl.isEmpty
            ? const ColoredBox(
                color: Color(0xFF34465C),
                child: Icon(Icons.person, color: Colors.white, size: 90),
              )
            : Image.network(
                photoUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: Color(0xFF34465C),
                  child: Icon(Icons.person, color: Colors.white, size: 90),
                ),
              ),
          ),
        ))),
        Positioned(left: 20, right: 20, bottom: 18, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              )),
              Text(_flag(country), style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              Icon(
                gender.toLowerCase() == 'female' ? Icons.female : Icons.male,
                color: gender.toLowerCase() == 'female'
                    ? const Color(0xFFFF82C8)
                    : const Color(0xFF61BDFF),
                size: 28,
              ),
            ]),
            const SizedBox(height: 7),
            GestureDetector(
              onTap: () => _copyId(context),
              child: Text(
                'ID: $publicId   ⧉',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 13),
            Wrap(spacing: 7, runSpacing: 7, children: [
              _badge('VIP $vipLevel', const Color(0xFFFFC83D)),
              _badge('LV$sendingLevel', const Color(0xFFE6B64D)),
              _badge('LV$receivingLevel', const Color(0xFFE66AC4)),
              if (isOwner) _badge('APPS OWNER', const Color(0xFF20C98B)),
            ]),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFD9A85B),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Agency',
                style: TextStyle(
                  color: Colors.white,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        )),
      ])),
    ]),
  );

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withOpacity(.18),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w900),
    ),
  );

  Widget _stats() => Container(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF83D8F2), Color(0xFF72EDC2)],
      ),
      borderRadius: BorderRadius.circular(17),
    ),
    child: Row(children: [
      _stat(visitors, 'Visitors'),
      _stat(following, 'Following'),
      _stat(followers, 'Followers'),
    ]),
  );

  Widget _stat(int value, String label) => Expanded(child: Column(children: [
    Text(
      '$value',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 25,
        fontWeight: FontWeight.w900,
      ),
    ),
    const SizedBox(height: 3),
    Text(label, style: const TextStyle(color: Colors.white, fontSize: 15)),
  ]));

  Widget _relationship(String title, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Icon(Icons.workspace_premium, color: color, size: 36),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            color: ink,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
      ]),
      const SizedBox(height: 10),
      Container(
        height: 112,
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Row(children: [
          Icon(Icons.link_off, color: color, size: 32),
          const SizedBox(width: 12),
          const Expanded(child: Text(
            'Not linked yet',
            style: TextStyle(color: ink, fontWeight: FontWeight.w700),
          )),
        ]),
      ),
    ],
  );

  String _flag(String value) {
    switch (value.toLowerCase()) {
      case 'bangladesh': return '🇧🇩';
      case 'india': return '🇮🇳';
      case 'pakistan': return '🇵🇰';
      case 'philippines': return '🇵🇭';
      default: return '🌍';
    }
  }
}
