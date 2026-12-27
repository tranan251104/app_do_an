import 'package:flutter/material.dart';

const _logos = {
  'PREP': 'prep.vn',
  'STUDY4': 'study4.com',
  'Udemy': 'udemy.com',
  'edX': 'edx.org',
  'FAHASA': 'fahasa.com',
  'Bệnh viện Tâm Anh': 'tamanhhospital.vn',
  'MEDLATEC': 'medlatec.vn',
  'Long Châu': 'nhathuoclongchau.com.vn',
  'Nhà thuốc Việt': 'nhathuocviet.vn',
  'Cứu hộ 116': 'cuuho116.vn',
  'VinFast': 'vinfastauto.com',
  'EV One': 'ev-one.vn',
  'V-Green': 'vgreen.net',
  'UNICEF': 'unicef.org',
  'Save the Children': 'savethechildren.net',
  'Hội Chữ thập đỏ Việt Nam': 'redcross.org.vn',
  'IFRC': 'ifrc.org',
  'WWF': 'worldwildlife.org',
  'Greenpeace': 'greenpeace.org',
  'Dropbox': 'dropbox.com',
  'Microsoft': 'microsoft.com',
  'Viettel': 'viettel.vn',
  'MobiFone': 'mobifone.vn',
  'VinaPhone': 'vinaphone.com.vn',
  'Vietnamobile': 'vietnamobile.com.vn',
  'Garena': 'garena.vn',
  'CGV': 'cgv.id',
  "LOTTE Mart": 'lottemart.vn',
  "KFC": 'kfc.com',
  "Highlands Coffee": 'highlandscoffee.com.vn',
  "Lazada": 'lazada.com',
  "WinMart": 'winmart.vn',
  "Agoda": 'agoda.com',
  "Apple Store": 'apple.com',
  "FPT Shop": 'fptshop.com.vn',
  "Canifa": 'canifa.com',
  "H&M": 'hm.com',
  "Guardian": 'guardian.com.vn',
  "Pharmacity": 'pharmacity.vn',
  "Decathlon": 'decathlon.vn',
  "ShopeeFood": 'shopeefood.vn',
  "Pizza 4P's": 'pizza4ps.com',
  "Starbucks": 'starbucks.com',
  "Burger King": 'bk.com',
  "Sapporo Beer": 'sapporovietnam.com.vn',
  "Metro Hà Nội": 'hanoimetro.net.vn',
  "Thế Giới Di Động": 'thegioididong.com',
  "Điện Máy Xanh": 'dienmayxanh.com',
  "CellphoneS": 'cellphones.com.vn',
  "Uniqlo": 'uniqlo.com',
  "Zara": 'zara.com',
  "Vinpearl": 'vinpearl.com',
  "Furama Resort Đà Nẵng": 'furamavietnam.com',
  "MEDIC Hòa Hảo": 'medic.com.vn',
  "California Fitness": 'cali.vn',
  "Coursera": 'coursera.org',
  "IELTS Fighter": 'ielts-fighter.com',
  "CG3D": 'cg3d.com.vn',
  "Con Cưng": 'concung.com',
  "PetMart": 'petmart.vn',
  'BeCar': 'be.com.vn',
  'Xe khách Phương Trang': 'futabus.vn',
  'Green SM Food': 'xanhsm.com',
  'Galaxy': 'galaxycine.vn',
  'SPX': 'spx.vn',
  'FPT Play': 'fptplay.vn',
  'Ticketbox': 'ticketbox.vn',
  'VieON': 'vieon.vn',
  'Shopee': 'shopee.vn',
  'Grab': 'grab.com',
  'Be': 'be.com.vn',
  'Traveloka': 'traveloka.com',
  'Tiki': 'tiki.vn',
  'Netflix': 'netflix.com',
  'Bệnh viện Vinmec': 'vinmec.com',
  'Vietnam Airlines': 'vietnamairlines.com',
  'The Coffee House': 'thecoffeehouse.com',
  'VETC': 'vetc.vn',
  'ePass': 'epass-vdtc.com.vn',
  'EVN Hà Nội': 'evnhanoi.vn',
  'EVN': 'evnspc.vn',
  'Sawaco TP.HCM': 'sawaco.com.vn',
  'Nước sạch Hà Nội': 'hawacom.vn',
  'DNP Water': 'dnpwater.vn',
  'Biwase Bình Dương': 'biwase.com.vn',
  'Viwasupco': 'viwasupco.com.vn',
  'FPT Telecom': 'fpt.vn',
  'VNPT': 'vnpt.com.vn',
  'SCTV': 'sctv.com.vn',
  'CMC Telecom': 'cmctelecom.vn',
  'NetNam': 'netnam.vn',
  'VTVcab': 'vtvcab.com.vn',
  'K+': 'kplus.vn',
  'MyTV': 'mytv.com.vn',
  'SISap': 'sisap.vn',
  'MISA CukCuk': 'cukcuk.vn',
  'JETPAY': 'jetpay.vn',
  'Vinhomes': 'vinhomes.vn',
  'Novaland': 'novaland.com.vn',
  'Prudential': 'prudential.com.vn',
  'Manulife': 'manulife.com.vn',
  'AIA': 'aia.com.vn',
  'Dai-ichi Life': 'dai-ichi-life.com.vn',
  'Bảo Việt': 'baoviet.com',
  'Citenco TP.HCM': 'citenco.com.vn',
  'Môi trường đô thị Hà Nội': 'urenco.com.vn',
  'Môi trường Đà Nẵng': 'moitruongdothidanang.com.vn',
  'Vietjet Air': 'vietjetair.com',
  'Bamboo Airways': 'bambooairways.com',
  'Vietravel Airlines': 'vietravelairlines.com',
  'Xanh SM': 'xanhsm.com',
  'Phương Trang': 'futabus.vn',
  'Đường sắt Việt Nam': 'dsvn.vn',
  'Thành Bưởi': 'thanhbuoi.com.vn',
  'Hải Âu': 'haiaubus.vn',
  'Văn Minh': 'vanminh76.vn',
  'Sao Việt': 'xesaoviet.com.vn',
};

String _brandName(String name) {
  if (name.startsWith('Viettel ')) return 'Viettel';
  if (name.startsWith('MobiFone ')) return 'MobiFone';
  if (name.startsWith('EVN ') && name != 'EVN Hà Nội') return 'EVN';
  if (name.startsWith('Đường Sắt Việt Nam')) return 'Đường sắt Việt Nam';
  return name;
}

class ProviderLogo extends StatelessWidget {
  const ProviderLogo(this.name, {super.key, this.size = 32, this.fallback});

  final String name;
  final double size;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    if (name == 'AnPay' || name == 'Nhà trọ liên kết AnPay') {
      return Image.asset(
        'assets/images/AnPay.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticLabel: 'AnPay',
      );
    }
    final domain = _logos[_brandName(name)];
    if (domain == null && fallback != null) return fallback!;
    final symbol = switch (name) {
      _ when name.startsWith('AnPay ') => Icons.account_balance_wallet_outlined,
      'Đại học Quốc gia' => Icons.account_balance_rounded,
      'Ký túc xá' => Icons.bed_rounded,
      'Chung cư mini' => Icons.apartment,
      _ => Icons.business_outlined,
    };
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * .25),
      ),
      child: domain != null
          ? Image.asset(
              domain == 'canifa.com'
                  ? 'assets/images/brand_canifa.com.jpg'
                  : 'assets/images/brand_$domain.png',
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            )
          : name == 'Gmobile' || name == 'SSC - Học phí trực tuyến'
          ? FittedBox(
              child: Text(
                name == 'Gmobile' ? 'G' : 'SSC',
                style: TextStyle(
                  color: name == 'Gmobile'
                      ? Colors.deepOrange
                      : Colors.blue.shade800,
                  fontWeight: FontWeight.w900,
                ),
              ),
            )
          : Icon(
              symbol,
              size: size * .7,
              color: Theme.of(context).colorScheme.primary,
            ),
    );
  }
}

class ProviderLabel extends StatelessWidget {
  const ProviderLabel(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ProviderLogo(name),
        const SizedBox(width: 10),
        Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

class ProviderDropdown extends StatelessWidget {
  const ProviderDropdown({
    super.key,
    required this.label,
    required this.providers,
    required this.value,
    required this.onSelected,
  });

  final String label;
  final Iterable<String> providers;
  final String? value;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ButtonTheme.fromButtonThemeData(
      data: ButtonTheme.of(context).copyWith(alignedDropdown: true),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        borderRadius: BorderRadius.circular(14),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: [
          for (final provider in providers)
            DropdownMenuItem(value: provider, child: ProviderLabel(provider)),
        ],
        onChanged: (provider) {
          if (provider != null && provider != value) onSelected(provider);
        },
      ),
    );
  }
}
