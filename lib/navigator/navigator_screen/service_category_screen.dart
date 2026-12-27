import 'package:app_do_an/features/payment/presentation/demo_utility_checkout_screen.dart';
import 'package:app_do_an/navigator/navigator_widget/provider_logo.dart';
import 'package:app_do_an/navigator/navigator_widget/wallet_balance_card.dart';
import 'package:app_do_an/navigator/navigator_screen/toll_service_screen.dart';
import 'package:flutter/material.dart';

typedef ServiceOption = ({String name, int amount});

// Demo prices are in VND. Each tier scales the base price of an offer.
List<ServiceOption> _variants(
  Map<String, int> offers,
  Map<String, double> tiers,
) => List.unmodifiable([
  for (final offer in offers.entries)
    for (final tier in tiers.entries)
      (
        name: '${offer.key} · ${tier.key}',
        amount: (offer.value * tier.value).round(),
      ),
]);

final serviceCategories = {
  "Mua sắm": (
    subtitle: "Chọn hình thức thanh toán mua sắm.",
    services: [
      ServiceCategoryItem(
        label: 'Siêu thị & cửa hàng',
        icon: Icons.storefront,
        packagesByProvider: {
          'WinMart': const [
            (name: 'Giỏ hàng nhỏ', amount: 50000),
            (name: 'Giỏ hàng gia đình', amount: 150000),
            (name: 'Rau củ · Gói nhỏ', amount: 25000),
            (name: 'Rau củ · Gói vừa', amount: 50000),
            (name: 'Rau củ · Gói lớn', amount: 75000),
            (name: 'Trái cây · Gói nhỏ', amount: 45000),
            (name: 'Trái cây · Gói vừa', amount: 90000),
            (name: 'Trái cây · Gói lớn', amount: 135000),
            (name: 'Sữa tươi · Gói nhỏ', amount: 38000),
            (name: 'Sữa tươi · Gói vừa', amount: 76000),
            (name: 'Sữa tươi · Gói lớn', amount: 114000),
            (name: 'Thực phẩm khô · Gói nhỏ', amount: 55000),
            (name: 'Thực phẩm khô · Gói vừa', amount: 110000),
            (name: 'Thực phẩm khô · Gói lớn', amount: 165000),
            (name: 'Bánh kẹo · Gói nhỏ', amount: 39000),
            (name: 'Bánh kẹo · Gói vừa', amount: 78000),
            (name: 'Bánh kẹo · Gói lớn', amount: 117000),
            (name: 'Đồ gia dụng · Gói nhỏ', amount: 75000),
            (name: 'Đồ gia dụng · Gói vừa', amount: 150000),
            (name: 'Đồ gia dụng · Gói lớn', amount: 225000),
          ],
          "LOTTE Mart": _variants(
            {
              'Đồ ăn Hàn Quốc': 85000,
              'Trái cây nhập khẩu': 120000,
              'Bánh gạo': 48000,
              'Sữa chua': 52000,
              'Ngũ cốc': 69000,
            },
            {'1 giỏ': 1, '2 giỏ': 2, '3 giỏ': 3, '5 giỏ': 5},
          ),
          "Guardian": _variants(
            {
              'Chăm sóc da': 125000,
              'Chăm sóc tóc': 95000,
              'Dưỡng thể': 110000,
              'Vệ sinh cá nhân': 55000,
              'Chống nắng': 145000,
            },
            {'1 giỏ': 1, '2 giỏ': 2, '3 giỏ': 3, '5 giỏ': 5},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Thương mại điện tử',
        icon: Icons.shopping_cart,
        packagesByProvider: {
          'Shopee': const [
            (name: 'Đơn hàng tiêu chuẩn', amount: 75000),
            (name: 'Đơn hàng lớn', amount: 200000),
            (name: 'Phụ kiện điện thoại · 1 sản phẩm', amount: 59000),
            (name: 'Phụ kiện điện thoại · 2 sản phẩm', amount: 118000),
            (name: 'Phụ kiện điện thoại · 3 sản phẩm', amount: 177000),
            (name: 'Thời trang · 1 sản phẩm', amount: 129000),
            (name: 'Thời trang · 2 sản phẩm', amount: 258000),
            (name: 'Thời trang · 3 sản phẩm', amount: 387000),
            (name: 'Đồ dùng nhà bếp · 1 sản phẩm', amount: 89000),
            (name: 'Đồ dùng nhà bếp · 2 sản phẩm', amount: 178000),
            (name: 'Đồ dùng nhà bếp · 3 sản phẩm', amount: 267000),
            (name: 'Văn phòng phẩm · 1 sản phẩm', amount: 25000),
            (name: 'Văn phòng phẩm · 2 sản phẩm', amount: 50000),
            (name: 'Văn phòng phẩm · 3 sản phẩm', amount: 75000),
            (name: 'Đồ thể thao · 1 sản phẩm', amount: 99000),
            (name: 'Đồ thể thao · 2 sản phẩm', amount: 198000),
            (name: 'Đồ thể thao · 3 sản phẩm', amount: 297000),
            (name: 'Đồ trang trí · 1 sản phẩm', amount: 65000),
            (name: 'Đồ trang trí · 2 sản phẩm', amount: 130000),
            (name: 'Đồ trang trí · 3 sản phẩm', amount: 195000),
          ],
          "Lazada": _variants(
            {
              'Ốp lưng': 45000,
              'Đèn bàn': 110000,
              'Tai nghe': 149000,
              'Bình giữ nhiệt': 89000,
              'Túi đeo': 79000,
            },
            {'1 món': 1, '2 món': 2, '3 món': 3, '4 món': 4},
          ),
          "Tiki": _variants(
            {
              'Tiểu thuyết': 85000,
              'Truyện tranh': 35000,
              'Sổ tay': 29000,
              'Bút máy': 75000,
              'Bàn phím': 249000,
            },
            {'1 món': 1, '2 món': 2, '3 món': 3, '4 món': 4},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Voucher mua sắm',
        icon: Icons.card_giftcard,
        packagesByProvider: {
          'Lazada': const [
            (name: 'Voucher 50.000 đ', amount: 50000),
            (name: 'Voucher 100.000 đ', amount: 100000),
            (name: 'Voucher thời trang · 1 phiếu', amount: 30000),
            (name: 'Voucher thời trang · 2 phiếu', amount: 60000),
            (name: 'Voucher thời trang · 5 phiếu', amount: 150000),
            (name: 'Voucher điện tử · 1 phiếu', amount: 100000),
            (name: 'Voucher điện tử · 2 phiếu', amount: 200000),
            (name: 'Voucher điện tử · 5 phiếu', amount: 500000),
            (name: 'Voucher mỹ phẩm · 1 phiếu', amount: 25000),
            (name: 'Voucher mỹ phẩm · 2 phiếu', amount: 50000),
            (name: 'Voucher mỹ phẩm · 5 phiếu', amount: 125000),
            (name: 'Voucher gia dụng · 1 phiếu', amount: 50000),
            (name: 'Voucher gia dụng · 2 phiếu', amount: 100000),
            (name: 'Voucher gia dụng · 5 phiếu', amount: 250000),
            (name: 'Voucher thể thao · 1 phiếu', amount: 40000),
            (name: 'Voucher thể thao · 2 phiếu', amount: 80000),
            (name: 'Voucher thể thao · 5 phiếu', amount: 200000),
            (name: 'Voucher sách · 1 phiếu', amount: 15000),
            (name: 'Voucher sách · 2 phiếu', amount: 30000),
            (name: 'Voucher sách · 5 phiếu', amount: 75000),
          ],
          "Shopee": _variants(
            {
              'Phiếu thời trang trẻ em': 35000,
              'Phiếu nhà cửa': 55000,
              'Phiếu phụ kiện': 20000,
              'Phiếu du lịch': 90000,
              'Phiếu điện máy': 150000,
            },
            {'1 mã': 1, '2 mã': 2, '3 mã': 3, '5 mã': 5},
          ),
          "Tiki": _variants(
            {
              'Phiếu văn học': 25000,
              'Phiếu sách thiếu nhi': 40000,
              'Phiếu đồ chơi': 60000,
              'Phiếu văn phòng phẩm': 15000,
              'Phiếu công nghệ': 120000,
            },
            {'1 mã': 1, '2 mã': 2, '3 mã': 3, '5 mã': 5},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Thanh toán tại quầy',
        icon: Icons.point_of_sale,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Hóa đơn cửa hàng', amount: 35000),
            (name: 'Hóa đơn siêu thị', amount: 120000),
            (name: 'Quầy bánh · Đơn nhỏ', amount: 20000),
            (name: 'Quầy bánh · Đơn vừa', amount: 40000),
            (name: 'Quầy bánh · Đơn lớn', amount: 60000),
            (name: 'Quầy đồ uống · Đơn nhỏ', amount: 30000),
            (name: 'Quầy đồ uống · Đơn vừa', amount: 60000),
            (name: 'Quầy đồ uống · Đơn lớn', amount: 90000),
            (name: 'Quầy thực phẩm · Đơn nhỏ', amount: 45000),
            (name: 'Quầy thực phẩm · Đơn vừa', amount: 90000),
            (name: 'Quầy thực phẩm · Đơn lớn', amount: 135000),
            (name: 'Quầy lưu niệm · Đơn nhỏ', amount: 55000),
            (name: 'Quầy lưu niệm · Đơn vừa', amount: 110000),
            (name: 'Quầy lưu niệm · Đơn lớn', amount: 165000),
            (name: 'Quầy mỹ phẩm · Đơn nhỏ', amount: 75000),
            (name: 'Quầy mỹ phẩm · Đơn vừa', amount: 150000),
            (name: 'Quầy mỹ phẩm · Đơn lớn', amount: 225000),
            (name: 'Quầy sách · Đơn nhỏ', amount: 65000),
            (name: 'Quầy sách · Đơn vừa', amount: 130000),
            (name: 'Quầy sách · Đơn lớn', amount: 195000),
          ],
          "WinMart": _variants(
            {
              'Quầy rau sạch': 35000,
              'Quầy trái cây': 50000,
              'Quầy đồ nguội': 75000,
              'Quầy sữa': 48000,
              'Quầy thức ăn nhanh': 42000,
            },
            {'1 suất': 1, '2 suất': 2, '4 suất': 4, '6 suất': 6},
          ),
          "LOTTE Mart": _variants(
            {
              'Quầy sushi': 65000,
              'Quầy bánh mì': 29000,
              'Quầy món Hàn': 69000,
              'Quầy gà rán': 59000,
              'Quầy salad': 39000,
            },
            {'1 suất': 1, '2 suất': 2, '4 suất': 4, '6 suất': 6},
          ),
        },
      ),
    ],
  ),
  "Ăn uống": (
    subtitle: "Chọn dịch vụ ăn uống.",
    services: [
      ServiceCategoryItem(
        label: 'Đặt món',
        icon: Icons.delivery_dining,
        packagesByProvider: {
          'ShopeeFood': const [
            (name: 'Cơm trưa', amount: 45000),
            (name: 'Combo hai người', amount: 95000),
            (name: 'Phở bò · 1 phần', amount: 45000),
            (name: 'Phở bò · 2 phần', amount: 90000),
            (name: 'Phở bò · 4 phần', amount: 180000),
            (name: 'Bún chả · 1 phần', amount: 40000),
            (name: 'Bún chả · 2 phần', amount: 80000),
            (name: 'Bún chả · 4 phần', amount: 160000),
            (name: 'Cơm gà · 1 phần', amount: 50000),
            (name: 'Cơm gà · 2 phần', amount: 100000),
            (name: 'Cơm gà · 4 phần', amount: 200000),
            (name: 'Bánh mì · 1 phần', amount: 25000),
            (name: 'Bánh mì · 2 phần', amount: 50000),
            (name: 'Bánh mì · 4 phần', amount: 100000),
            (name: 'Mì xào · 1 phần', amount: 35000),
            (name: 'Mì xào · 2 phần', amount: 70000),
            (name: 'Mì xào · 4 phần', amount: 140000),
            (name: 'Gỏi cuốn · 1 phần', amount: 30000),
            (name: 'Gỏi cuốn · 2 phần', amount: 60000),
            (name: 'Gỏi cuốn · 4 phần', amount: 120000),
          ],
          "Grab": _variants(
            {
              'Bún bò Huế': 55000,
              'Cơm tấm': 49000,
              'Bánh cuốn': 35000,
              'Bún thịt nướng': 45000,
              'Hủ tiếu': 42000,
            },
            {'1 phần': 1, '2 phần': 2, '3 phần': 3, '4 phần': 4},
          ),
          "Green SM Food": _variants(
            {
              'Bánh đa cua': 45000,
              'Mì Quảng': 50000,
              'Cháo sườn': 35000,
              'Bún cá': 40000,
              'Cơm rang': 48000,
            },
            {'1 phần': 1, '2 phần': 2, '3 phần': 3, '4 phần': 4},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Đặt bàn',
        icon: Icons.table_restaurant,
        packagesByProvider: {
          "Pizza 4P's": const [
            (name: 'Đặt cọc bàn 2 người', amount: 100000),
            (name: 'Đặt cọc bàn 4 người', amount: 200000),
            (name: 'Cọc bàn sân vườn · 2 khách', amount: 100000),
            (name: 'Cọc bàn sân vườn · 4 khách', amount: 200000),
            (name: 'Cọc bàn sân vườn · 6 khách', amount: 300000),
            (name: 'Cọc bàn cạnh cửa sổ · 2 khách', amount: 90000),
            (name: 'Cọc bàn cạnh cửa sổ · 4 khách', amount: 180000),
            (name: 'Cọc bàn cạnh cửa sổ · 6 khách', amount: 270000),
            (name: 'Cọc bàn phòng riêng · 2 khách', amount: 160000),
            (name: 'Cọc bàn phòng riêng · 4 khách', amount: 320000),
            (name: 'Cọc bàn phòng riêng · 6 khách', amount: 480000),
            (name: 'Cọc bàn sinh nhật · 2 khách', amount: 130000),
            (name: 'Cọc bàn sinh nhật · 4 khách', amount: 260000),
            (name: 'Cọc bàn sinh nhật · 6 khách', amount: 390000),
            (name: 'Cọc bàn tầng thượng · 2 khách', amount: 120000),
            (name: 'Cọc bàn tầng thượng · 4 khách', amount: 240000),
            (name: 'Cọc bàn tầng thượng · 6 khách', amount: 360000),
            (name: 'Cọc bàn trong nhà · 2 khách', amount: 80000),
            (name: 'Cọc bàn trong nhà · 4 khách', amount: 160000),
            (name: 'Cọc bàn trong nhà · 6 khách', amount: 240000),
          ],
          "The Coffee House": _variants(
            {
              'Cọc bàn làm việc': 25000,
              'Cọc bàn họp': 35000,
              'Cọc bàn ban công': 30000,
              'Cọc bàn đọc sách': 20000,
              'Cọc bàn nhóm': 28000,
            },
            {'2 khách': 2, '4 khách': 4, '6 khách': 6, '8 khách': 8},
          ),
          "Burger King": _variants(
            {
              'Cọc bàn tiệc': 55000,
              'Cọc bàn gia đình': 40000,
              'Cọc bàn liên hoan': 45000,
              'Cọc bàn ngoài trời': 35000,
              'Cọc bàn góc': 39000,
            },
            {'2 khách': 2, '4 khách': 4, '6 khách': 6, '8 khách': 8},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Cà phê & đồ uống',
        icon: Icons.local_cafe,
        packagesByProvider: {
          'Highlands Coffee': const [
            (name: 'Cà phê sữa', amount: 35000),
            (name: 'Trà đào', amount: 49000),
            (name: 'Cà phê đen · Cỡ S', amount: 29000),
            (name: 'Cà phê đen · Cỡ M', amount: 33000),
            (name: 'Cà phê đen · Cỡ L', amount: 38000),
            (name: 'Bạc xỉu · Cỡ S', amount: 35000),
            (name: 'Bạc xỉu · Cỡ M', amount: 40000),
            (name: 'Bạc xỉu · Cỡ L', amount: 46000),
            (name: 'Trà sen · Cỡ S', amount: 39000),
            (name: 'Trà sen · Cỡ M', amount: 45000),
            (name: 'Trà sen · Cỡ L', amount: 51000),
            (name: 'Trà vải · Cỡ S', amount: 42000),
            (name: 'Trà vải · Cỡ M', amount: 48000),
            (name: 'Trà vải · Cỡ L', amount: 55000),
            (name: 'Matcha latte · Cỡ S', amount: 45000),
            (name: 'Matcha latte · Cỡ M', amount: 52000),
            (name: 'Matcha latte · Cỡ L', amount: 59000),
            (name: 'Ca cao sữa · Cỡ S', amount: 38000),
            (name: 'Ca cao sữa · Cỡ M', amount: 44000),
            (name: 'Ca cao sữa · Cỡ L', amount: 49000),
          ],
          "Starbucks": _variants(
            {
              'Americano': 55000,
              'Caramel Macchiato': 79000,
              'Cold Brew': 69000,
              'Cappuccino': 65000,
              'Mocha': 75000,
            },
            {'1 ly': 1, '2 ly': 2, '3 ly': 3, '4 ly': 4},
          ),
          "The Coffee House": _variants(
            {
              'Trà nhãn': 49000,
              'Cà phê muối': 45000,
              'Trà sữa ô long': 55000,
              'Espresso': 39000,
              'Đá xay sô cô la': 59000,
            },
            {'1 ly': 1, '2 ly': 2, '3 ly': 3, '4 ly': 4},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Ưu đãi ẩm thực',
        icon: Icons.local_offer,
        packagesByProvider: {
          'KFC': const [
            (name: 'Voucher cá nhân', amount: 50000),
            (name: 'Voucher gia đình', amount: 150000),
            (name: 'Combo gà rán · 1 người', amount: 55000),
            (name: 'Combo gà rán · 2 người', amount: 110000),
            (name: 'Combo gà rán · 4 người', amount: 220000),
            (name: 'Combo burger · 1 người', amount: 49000),
            (name: 'Combo burger · 2 người', amount: 98000),
            (name: 'Combo burger · 4 người', amount: 196000),
            (name: 'Combo cơm gà · 1 người', amount: 59000),
            (name: 'Combo cơm gà · 2 người', amount: 118000),
            (name: 'Combo cơm gà · 4 người', amount: 236000),
            (name: 'Combo gà viên · 1 người', amount: 39000),
            (name: 'Combo gà viên · 2 người', amount: 78000),
            (name: 'Combo gà viên · 4 người', amount: 156000),
            (name: 'Combo khoai chiên · 1 người', amount: 29000),
            (name: 'Combo khoai chiên · 2 người', amount: 58000),
            (name: 'Combo khoai chiên · 4 người', amount: 116000),
            (name: 'Combo bánh trứng · 1 người', amount: 35000),
            (name: 'Combo bánh trứng · 2 người', amount: 70000),
            (name: 'Combo bánh trứng · 4 người', amount: 140000),
          ],
          "Burger King": _variants(
            {
              'Burger bò nướng': 69000,
              'Burger cá': 55000,
              'Burger phô mai': 65000,
              'Burger gà giòn': 59000,
              'Burger bò đôi': 99000,
            },
            {'1 người': 1, '2 người': 2, '3 người': 3, '4 người': 4},
          ),
          "Pizza 4P's": _variants(
            {
              'Pizza phô mai': 125000,
              'Pizza hải sản': 145000,
              'Mì Ý cua': 110000,
              'Salad rau': 65000,
              'Pizza nấm': 115000,
            },
            {'1 người': 1, '2 người': 2, '3 người': 3, '4 người': 4},
          ),
        },
      ),
    ],
  ),
  "Giáo dục": (
    subtitle: "Chọn khóa học, học liệu hoặc chứng chỉ.",
    services: [
      ServiceCategoryItem(
        label: 'Khóa học trực tuyến',
        icon: Icons.laptop_chromebook,
        packagesByProvider: {
          'Coursera': const [
            (name: 'Tin học văn phòng', amount: 99000),
            (name: 'Phân tích dữ liệu', amount: 199000),
            (name: 'Lập trình Python · Nhập môn', amount: 99000),
            (name: 'Lập trình Python · Nâng cao', amount: 149000),
            (name: 'Lập trình Python · Trọn bộ', amount: 218000),
            (name: 'Thiết kế đồ họa · Nhập môn', amount: 119000),
            (name: 'Thiết kế đồ họa · Nâng cao', amount: 179000),
            (name: 'Thiết kế đồ họa · Trọn bộ', amount: 262000),
            (name: 'Tiếng Anh giao tiếp · Nhập môn', amount: 79000),
            (name: 'Tiếng Anh giao tiếp · Nâng cao', amount: 119000),
            (name: 'Tiếng Anh giao tiếp · Trọn bộ', amount: 174000),
            (name: 'Quản lý dự án · Nhập môn', amount: 139000),
            (name: 'Quản lý dự án · Nâng cao', amount: 209000),
            (name: 'Quản lý dự án · Trọn bộ', amount: 306000),
            (name: 'Tiếp thị số · Nhập môn', amount: 89000),
            (name: 'Tiếp thị số · Nâng cao', amount: 134000),
            (name: 'Tiếp thị số · Trọn bộ', amount: 196000),
            (name: 'Thiết kế web · Nhập môn', amount: 109000),
            (name: 'Thiết kế web · Nâng cao', amount: 164000),
            (name: 'Thiết kế web · Trọn bộ', amount: 240000),
          ],
          "Udemy": _variants(
            {
              'Flutter': 119000,
              'Excel': 79000,
              'Nhiếp ảnh': 99000,
              'Blender': 139000,
              'JavaScript': 129000,
            },
            {'Cơ bản': 1, 'Thực hành': 1.3, 'Nâng cao': 1.6, 'Trọn khóa': 2.5},
          ),
          "edX": _variants(
            {
              'Khoa học máy tính': 149000,
              'Thống kê': 119000,
              'Tài chính': 159000,
              'Kinh tế học': 139000,
              'Trí tuệ nhân tạo': 189000,
            },
            {'Cơ bản': 1, 'Thực hành': 1.3, 'Nâng cao': 1.6, 'Trọn khóa': 2.5},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Sách & học liệu',
        icon: Icons.menu_book,
        packagesByProvider: {
          'Tiki': const [
            (name: 'Sách ngoại ngữ', amount: 85000),
            (name: 'Bộ giáo trình', amount: 150000),
            (name: 'Sách toán · Bản điện tử', amount: 60000),
            (name: 'Sách toán · Bìa mềm', amount: 84000),
            (name: 'Sách toán · Bìa cứng', amount: 120000),
            (name: 'Sách khoa học · Bản điện tử', amount: 70000),
            (name: 'Sách khoa học · Bìa mềm', amount: 98000),
            (name: 'Sách khoa học · Bìa cứng', amount: 140000),
            (name: 'Sách kỹ năng · Bản điện tử', amount: 55000),
            (name: 'Sách kỹ năng · Bìa mềm', amount: 77000),
            (name: 'Sách kỹ năng · Bìa cứng', amount: 110000),
            (name: 'Sách lịch sử · Bản điện tử', amount: 80000),
            (name: 'Sách lịch sử · Bìa mềm', amount: 112000),
            (name: 'Sách lịch sử · Bìa cứng', amount: 160000),
            (name: 'Sách lập trình · Bản điện tử', amount: 95000),
            (name: 'Sách lập trình · Bìa mềm', amount: 133000),
            (name: 'Sách lập trình · Bìa cứng', amount: 190000),
            (name: 'Sách kinh tế · Bản điện tử', amount: 90000),
            (name: 'Sách kinh tế · Bìa mềm', amount: 126000),
            (name: 'Sách kinh tế · Bìa cứng', amount: 180000),
          ],
          "FAHASA": _variants(
            {
              'Truyện thiếu nhi': 35000,
              'Sách kinh doanh': 95000,
              'Sách nghệ thuật': 120000,
              'Sách du lịch': 89000,
              'Truyện ngắn': 59000,
            },
            {'1 cuốn': 1, '2 cuốn': 2, '3 cuốn': 3, '5 cuốn': 5},
          ),
          "Shopee": _variants(
            {
              'Vở luyện chữ': 25000,
              'Sách tô màu': 29000,
              'Bài tập tiếng Anh': 49000,
              'Sách ôn thi': 75000,
              'Sổ từ vựng': 39000,
            },
            {'1 cuốn': 1, '2 cuốn': 2, '3 cuốn': 3, '5 cuốn': 5},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Luyện thi',
        icon: Icons.quiz,
        packagesByProvider: {
          'IELTS Fighter': const [
            (name: 'Bộ đề luyện đọc', amount: 59000),
            (name: 'Thi thử', amount: 120000),
            (name: 'Luyện nghe · 1 tháng', amount: 49000),
            (name: 'Luyện nghe · 3 tháng', amount: 123000),
            (name: 'Luyện nghe · 6 tháng', amount: 196000),
            (name: 'Luyện nói · 1 tháng', amount: 69000),
            (name: 'Luyện nói · 3 tháng', amount: 173000),
            (name: 'Luyện nói · 6 tháng', amount: 276000),
            (name: 'Luyện viết · 1 tháng', amount: 79000),
            (name: 'Luyện viết · 3 tháng', amount: 198000),
            (name: 'Luyện viết · 6 tháng', amount: 316000),
            (name: 'Từ vựng · 1 tháng', amount: 39000),
            (name: 'Từ vựng · 3 tháng', amount: 98000),
            (name: 'Từ vựng · 6 tháng', amount: 156000),
            (name: 'Ngữ pháp · 1 tháng', amount: 45000),
            (name: 'Ngữ pháp · 3 tháng', amount: 113000),
            (name: 'Ngữ pháp · 6 tháng', amount: 180000),
            (name: 'Đề tổng hợp · 1 tháng', amount: 89000),
            (name: 'Đề tổng hợp · 3 tháng', amount: 223000),
            (name: 'Đề tổng hợp · 6 tháng', amount: 356000),
          ],
          "PREP": _variants(
            {
              'IELTS Speaking AI': 99000,
              'IELTS Writing Task 2': 129000,
              'TOEIC 4 kỹ năng': 119000,
              'HSK 3': 89000,
              'VSTEP B2': 109000,
            },
            {'1 tháng': 1, '3 tháng': 2.5, '6 tháng': 4, '12 tháng': 7},
          ),
          "STUDY4": _variants(
            {
              'IELTS Intensive Listening': 79000,
              'TOEIC 650+': 69000,
              'IELTS Reading Practice': 89000,
              'TOEIC 850+': 109000,
              'Từ vựng IELTS theo chủ đề': 59000,
            },
            {'1 tháng': 1, '3 tháng': 2.5, '6 tháng': 4, '12 tháng': 7},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Chứng chỉ kỹ năng',
        icon: Icons.workspace_premium,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Tin học cơ bản', amount: 150000),
            (name: 'Kỹ năng giao tiếp', amount: 200000),
            (name: 'Bảng tính · Ôn tập', amount: 120000),
            (name: 'Bảng tính · Lệ phí thi', amount: 180000),
            (name: 'Bảng tính · Ôn tập và thi', amount: 300000),
            (name: 'Trình chiếu · Ôn tập', amount: 95000),
            (name: 'Trình chiếu · Lệ phí thi', amount: 143000),
            (name: 'Trình chiếu · Ôn tập và thi', amount: 238000),
            (name: 'Soạn thảo · Ôn tập', amount: 90000),
            (name: 'Soạn thảo · Lệ phí thi', amount: 135000),
            (name: 'Soạn thảo · Ôn tập và thi', amount: 225000),
            (name: 'Thiết kế · Ôn tập', amount: 150000),
            (name: 'Thiết kế · Lệ phí thi', amount: 225000),
            (name: 'Thiết kế · Ôn tập và thi', amount: 375000),
            (name: 'Quản lý dự án · Ôn tập', amount: 180000),
            (name: 'Quản lý dự án · Lệ phí thi', amount: 270000),
            (name: 'Quản lý dự án · Ôn tập và thi', amount: 450000),
            (name: 'Ngoại ngữ · Ôn tập', amount: 200000),
            (name: 'Ngoại ngữ · Lệ phí thi', amount: 300000),
            (name: 'Ngoại ngữ · Ôn tập và thi', amount: 500000),
          ],
          "Coursera": _variants(
            {
              'Phân tích kinh doanh': 149000,
              'Thiết kế UX': 169000,
              'An ninh mạng': 189000,
              'Quản trị dữ liệu': 159000,
              'Tiếp thị trực tuyến': 119000,
            },
            {
              'Ôn luyện': 1,
              'Thi thử': 1.2,
              'Thi chứng chỉ': 2,
              'Trọn gói': 2.8,
            },
          ),
          "edX": _variants(
            {
              'Khoa học dữ liệu': 199000,
              'Quản lý sản phẩm': 179000,
              'Điện toán đám mây': 209000,
              'Kế toán': 139000,
              'Giao tiếp công sở': 129000,
            },
            {
              'Ôn luyện': 1,
              'Thi thử': 1.2,
              'Thi chứng chỉ': 2,
              'Trọn gói': 2.8,
            },
          ),
        },
      ),
    ],
  ),
  "Y tế": (
    subtitle: "Chọn dịch vụ chăm sóc sức khỏe.",
    services: [
      ServiceCategoryItem(
        label: 'Đặt lịch khám',
        icon: Icons.calendar_month,
        packagesByProvider: {
          'Bệnh viện Vinmec': const [
            (name: 'Khám tổng quát', amount: 150000),
            (name: 'Khám chuyên khoa', amount: 250000),
            (name: 'Khám mắt · Buổi sáng', amount: 150000),
            (name: 'Khám mắt · Buổi chiều', amount: 150000),
            (name: 'Khám mắt · Ngoài giờ', amount: 195000),
            (name: 'Khám da liễu · Buổi sáng', amount: 180000),
            (name: 'Khám da liễu · Buổi chiều', amount: 180000),
            (name: 'Khám da liễu · Ngoài giờ', amount: 234000),
            (name: 'Khám tai mũi họng · Buổi sáng', amount: 170000),
            (name: 'Khám tai mũi họng · Buổi chiều', amount: 170000),
            (name: 'Khám tai mũi họng · Ngoài giờ', amount: 221000),
            (name: 'Khám nội khoa · Buổi sáng', amount: 200000),
            (name: 'Khám nội khoa · Buổi chiều', amount: 200000),
            (name: 'Khám nội khoa · Ngoài giờ', amount: 260000),
            (name: 'Khám nhi · Buổi sáng', amount: 190000),
            (name: 'Khám nhi · Buổi chiều', amount: 190000),
            (name: 'Khám nhi · Ngoài giờ', amount: 247000),
            (name: 'Khám răng · Buổi sáng', amount: 160000),
            (name: 'Khám răng · Buổi chiều', amount: 160000),
            (name: 'Khám răng · Ngoài giờ', amount: 208000),
          ],
          "Bệnh viện Tâm Anh": _variants(
            {
              'Khám tim mạch': 250000,
              'Khám thần kinh': 260000,
              'Khám cơ xương khớp': 220000,
              'Khám hô hấp': 200000,
              'Khám tiêu hóa': 230000,
            },
            {
              'Sáng ngày thường': 1,
              'Chiều ngày thường': 1,
              'Buổi tối': 1.2,
              'Cuối tuần': 1.3,
            },
          ),
          "MEDLATEC": _variants(
            {
              'Khám dinh dưỡng': 180000,
              'Khám nội tiết': 210000,
              'Khám gia đình': 170000,
              'Khám tiết niệu': 190000,
              'Khám dị ứng': 200000,
            },
            {
              'Sáng ngày thường': 1,
              'Chiều ngày thường': 1,
              'Buổi tối': 1.2,
              'Cuối tuần': 1.3,
            },
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Gói khám sức khỏe',
        icon: Icons.medical_services,
        packagesByProvider: {
          'Bệnh viện Vinmec': const [
            (name: 'Gói cơ bản', amount: 300000),
            (name: 'Gói nâng cao', amount: 500000),
            (name: 'Sức khỏe học đường · Cơ bản', amount: 200000),
            (name: 'Sức khỏe học đường · Mở rộng', amount: 300000),
            (name: 'Sức khỏe học đường · Toàn diện', amount: 400000),
            (name: 'Sức khỏe văn phòng · Cơ bản', amount: 350000),
            (name: 'Sức khỏe văn phòng · Mở rộng', amount: 525000),
            (name: 'Sức khỏe văn phòng · Toàn diện', amount: 700000),
            (name: 'Sức khỏe gia đình · Cơ bản', amount: 600000),
            (name: 'Sức khỏe gia đình · Mở rộng', amount: 900000),
            (name: 'Sức khỏe gia đình · Toàn diện', amount: 1200000),
            (name: 'Sức khỏe người cao tuổi · Cơ bản', amount: 400000),
            (name: 'Sức khỏe người cao tuổi · Mở rộng', amount: 600000),
            (name: 'Sức khỏe người cao tuổi · Toàn diện', amount: 800000),
            (name: 'Sức khỏe thể thao · Cơ bản', amount: 300000),
            (name: 'Sức khỏe thể thao · Mở rộng', amount: 450000),
            (name: 'Sức khỏe thể thao · Toàn diện', amount: 600000),
            (name: 'Khám định kỳ · Cơ bản', amount: 250000),
            (name: 'Khám định kỳ · Mở rộng', amount: 375000),
            (name: 'Khám định kỳ · Toàn diện', amount: 500000),
          ],
          "MEDLATEC": _variants(
            {
              'Khám đầu vào': 220000,
              'Sức khỏe doanh nghiệp': 320000,
              'Tầm soát chuyển hóa': 450000,
              'Khám trước khi đi làm': 250000,
              'Sức khỏe sinh viên': 190000,
            },
            {
              'Tiêu chuẩn': 1,
              'Mở rộng': 1.4,
              'Chuyên sâu': 1.8,
              'Toàn diện': 2.2,
            },
          ),
          "Bệnh viện Tâm Anh": _variants(
            {
              'Khám tim mạch': 500000,
              'Sức khỏe vận động': 390000,
              'Khám hô hấp': 350000,
              'Sức khỏe tiêu hóa': 420000,
              'Khám sức khỏe trẻ em': 300000,
            },
            {
              'Tiêu chuẩn': 1,
              'Mở rộng': 1.4,
              'Chuyên sâu': 1.8,
              'Toàn diện': 2.2,
            },
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Xét nghiệm tại nhà',
        icon: Icons.science,
        packagesByProvider: {
          'MEDIC Hòa Hảo': const [
            (name: 'Gói tiêu chuẩn', amount: 120000),
            (name: 'Gói mở rộng', amount: 240000),
            (name: 'Đường huyết · 1 người', amount: 80000),
            (name: 'Đường huyết · 2 người', amount: 160000),
            (name: 'Đường huyết · 3 người', amount: 240000),
            (name: 'Mỡ máu · 1 người', amount: 110000),
            (name: 'Mỡ máu · 2 người', amount: 220000),
            (name: 'Mỡ máu · 3 người', amount: 330000),
            (name: 'Công thức máu · 1 người', amount: 90000),
            (name: 'Công thức máu · 2 người', amount: 180000),
            (name: 'Công thức máu · 3 người', amount: 270000),
            (name: 'Chức năng gan · 1 người', amount: 130000),
            (name: 'Chức năng gan · 2 người', amount: 260000),
            (name: 'Chức năng gan · 3 người', amount: 390000),
            (name: 'Chức năng thận · 1 người', amount: 120000),
            (name: 'Chức năng thận · 2 người', amount: 240000),
            (name: 'Chức năng thận · 3 người', amount: 360000),
            (name: 'Tổng phân tích nước tiểu · 1 người', amount: 70000),
            (name: 'Tổng phân tích nước tiểu · 2 người', amount: 140000),
            (name: 'Tổng phân tích nước tiểu · 3 người', amount: 210000),
          ],
          "MEDLATEC": _variants(
            {
              'Xét nghiệm HbA1c': 150000,
              'Xét nghiệm vitamin D': 200000,
              'Xét nghiệm axit uric': 90000,
              'Xét nghiệm sắt': 110000,
              'Xét nghiệm canxi': 80000,
            },
            {'1 người': 1, '2 người': 2, '3 người': 3, '4 người': 4},
          ),
          "Bệnh viện Vinmec": _variants(
            {
              'Xét nghiệm điện giải': 130000,
              'Xét nghiệm tuyến giáp': 240000,
              'Xét nghiệm ferritin': 160000,
              'Xét nghiệm vitamin B12': 220000,
              'Xét nghiệm protein': 100000,
            },
            {'1 người': 1, '2 người': 2, '3 người': 3, '4 người': 4},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Nhà thuốc',
        icon: Icons.local_pharmacy,
        packagesByProvider: {
          'Pharmacity': const [
            (name: 'Đơn hàng chăm sóc cá nhân', amount: 60000),
            (name: 'Bộ sơ cứu', amount: 100000),
            (name: 'Khẩu trang · 1 hộp', amount: 25000),
            (name: 'Khẩu trang · 2 hộp', amount: 50000),
            (name: 'Khẩu trang · 5 hộp', amount: 125000),
            (name: 'Băng cá nhân · 1 hộp', amount: 15000),
            (name: 'Băng cá nhân · 2 hộp', amount: 30000),
            (name: 'Băng cá nhân · 5 hộp', amount: 75000),
            (name: 'Gạc y tế · 1 hộp', amount: 20000),
            (name: 'Gạc y tế · 2 hộp', amount: 40000),
            (name: 'Gạc y tế · 5 hộp', amount: 100000),
            (name: 'Nước rửa tay · 1 hộp', amount: 35000),
            (name: 'Nước rửa tay · 2 hộp', amount: 70000),
            (name: 'Nước rửa tay · 5 hộp', amount: 175000),
            (name: 'Bông y tế · 1 hộp', amount: 18000),
            (name: 'Bông y tế · 2 hộp', amount: 36000),
            (name: 'Bông y tế · 5 hộp', amount: 90000),
            (name: 'Khăn sát khuẩn · 1 hộp', amount: 30000),
            (name: 'Khăn sát khuẩn · 2 hộp', amount: 60000),
            (name: 'Khăn sát khuẩn · 5 hộp', amount: 150000),
          ],
          "Long Châu": _variants(
            {
              'Bộ vệ sinh răng miệng': 65000,
              'Bộ chăm sóc da': 110000,
              'Bộ chăm sóc em bé': 150000,
              'Bộ vệ sinh tay': 45000,
              'Bộ chăm sóc mắt': 80000,
            },
            {'1 bộ': 1, '2 bộ': 2, '3 bộ': 3, '5 bộ': 5},
          ),
          "Nhà thuốc Việt": _variants(
            {
              'Bộ băng gạc': 35000,
              'Bộ vệ sinh du lịch': 59000,
              'Bộ chăm sóc tóc': 95000,
              'Bộ chăm sóc chân': 75000,
              'Bộ dụng cụ y tế': 145000,
            },
            {'1 bộ': 1, '2 bộ': 2, '3 bộ': 3, '5 bộ': 5},
          ),
        },
      ),
    ],
  ),
  "Giao thông": (
    subtitle: "Chọn dịch vụ cho phương tiện của bạn.",
    services: [
      ServiceCategoryItem.toll(),
      ServiceCategoryItem(
        label: 'Phí đỗ xe',
        icon: Icons.local_parking,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Vé đỗ xe 2 giờ', amount: 20000),
            (name: 'Vé đỗ xe cả ngày', amount: 80000),
            (name: 'Xe máy · 1 giờ', amount: 5000),
            (name: 'Xe máy · 3 giờ', amount: 10000),
            (name: 'Xe máy · 6 giờ', amount: 15000),
            (name: 'Xe máy · Qua đêm', amount: 25000),
            (name: 'Xe máy · 1 tuần', amount: 75000),
            (name: 'Xe máy · 1 tháng', amount: 225000),
            (name: 'Ô tô · 1 giờ', amount: 20000),
            (name: 'Ô tô · 3 giờ', amount: 40000),
            (name: 'Ô tô · 6 giờ', amount: 60000),
            (name: 'Ô tô · Qua đêm', amount: 100000),
            (name: 'Ô tô · 1 tuần', amount: 300000),
            (name: 'Ô tô · 1 tháng', amount: 900000),
            (name: 'Xe đạp · 1 giờ', amount: 2000),
            (name: 'Xe đạp · 3 giờ', amount: 4000),
            (name: 'Xe đạp · 6 giờ', amount: 6000),
            (name: 'Xe đạp · Qua đêm', amount: 10000),
            (name: 'Xe đạp · 1 tuần', amount: 30000),
            (name: 'Xe đạp · 1 tháng', amount: 90000),
          ],
          "VETC": _variants(
            {
              'Bãi xe sân bay': 35000,
              'Bãi xe trung tâm': 25000,
              'Bãi xe bệnh viện': 15000,
              'Bãi xe nhà ga': 20000,
              'Bãi xe khách sạn': 30000,
            },
            {'2 giờ': 1, '4 giờ': 2, '8 giờ': 3, '24 giờ': 5},
          ),
          "ePass": _variants(
            {
              'Bãi xe thương mại': 22000,
              'Bãi xe công viên': 12000,
              'Bãi xe văn phòng': 18000,
              'Bãi xe chung cư': 15000,
              'Bãi xe bến cảng': 24000,
            },
            {'2 giờ': 1, '4 giờ': 2, '8 giờ': 3, '24 giờ': 5},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Cứu hộ phương tiện',
        icon: Icons.car_repair,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Hỗ trợ tại chỗ', amount: 100000),
            (name: 'Kéo xe nội thành', amount: 250000),
            (name: 'Kích bình · Dưới 5 km', amount: 80000),
            (name: 'Kích bình · 5 đến 10 km', amount: 120000),
            (name: 'Kích bình · 10 đến 20 km', amount: 160000),
            (name: 'Vá lốp · Dưới 5 km', amount: 60000),
            (name: 'Vá lốp · 5 đến 10 km', amount: 90000),
            (name: 'Vá lốp · 10 đến 20 km', amount: 120000),
            (name: 'Thay bánh dự phòng · Dưới 5 km', amount: 90000),
            (name: 'Thay bánh dự phòng · 5 đến 10 km', amount: 135000),
            (name: 'Thay bánh dự phòng · 10 đến 20 km', amount: 180000),
            (name: 'Chở xe máy · Dưới 5 km', amount: 100000),
            (name: 'Chở xe máy · 5 đến 10 km', amount: 150000),
            (name: 'Chở xe máy · 10 đến 20 km', amount: 200000),
            (name: 'Cẩu xe · Dưới 5 km', amount: 300000),
            (name: 'Cẩu xe · 5 đến 10 km', amount: 450000),
            (name: 'Cẩu xe · 10 đến 20 km', amount: 600000),
            (name: 'Kéo xe · Dưới 5 km', amount: 180000),
            (name: 'Kéo xe · 5 đến 10 km', amount: 270000),
            (name: 'Kéo xe · 10 đến 20 km', amount: 360000),
          ],
          "Cứu hộ 116": _variants(
            {
              'Cẩu xe con': 200000,
              'Cẩu xe tải': 350000,
              'Cứu hộ ngập nước': 400000,
              'Vận chuyển xe máy': 100000,
              'Kéo xe hỏng': 180000,
            },
            {'5 km': 1, '10 km': 1.5, '20 km': 2, '30 km': 3},
          ),
          "VinFast": _variants(
            {
              'Hỗ trợ xe điện': 120000,
              'Vận chuyển xe điện': 250000,
              'Hỗ trợ lốp xe': 90000,
              'Cứu hộ pin': 150000,
              'Đưa xe về xưởng': 220000,
            },
            {'5 km': 1, '10 km': 1.5, '20 km': 2, '30 km': 3},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Sạc xe điện',
        icon: Icons.ev_station,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Sạc 10 kWh', amount: 35000),
            (name: 'Sạc 30 kWh', amount: 105000),
            (name: 'Sạc 5 kWh', amount: 17500),
            (name: 'Sạc 15 kWh', amount: 52500),
            (name: 'Sạc 20 kWh', amount: 70000),
            (name: 'Sạc 25 kWh', amount: 87500),
            (name: 'Sạc 35 kWh', amount: 122500),
            (name: 'Sạc 40 kWh', amount: 140000),
            (name: 'Sạc 45 kWh', amount: 157500),
            (name: 'Sạc 50 kWh', amount: 175000),
            (name: 'Sạc 55 kWh', amount: 192500),
            (name: 'Sạc 60 kWh', amount: 210000),
            (name: 'Sạc 65 kWh', amount: 227500),
            (name: 'Sạc 70 kWh', amount: 245000),
            (name: 'Sạc 75 kWh', amount: 262500),
            (name: 'Sạc 80 kWh', amount: 280000),
            (name: 'Sạc 85 kWh', amount: 297500),
            (name: 'Sạc 90 kWh', amount: 315000),
            (name: 'Sạc 95 kWh', amount: 332500),
            (name: 'Sạc 100 kWh', amount: 350000),
          ],
          "EV One": _variants(
            {
              'Trụ AC 7 kW': 3200,
              'Trụ AC 22 kW': 3400,
              'Trụ DC 30 kW': 3600,
              'Trụ DC 60 kW': 3800,
              'Trụ DC 120 kW': 4000,
            },
            {'5 kWh': 5, '10 kWh': 10, '20 kWh': 20, '40 kWh': 40},
          ),
          "V-Green": _variants(
            {
              'Sạc tại chung cư': 3000,
              'Sạc tại văn phòng': 3200,
              'Sạc tại trung tâm thương mại': 3500,
              'Sạc tại trạm dừng': 3800,
              'Sạc nhanh cao tốc': 4200,
            },
            {'5 kWh': 5, '10 kWh': 10, '20 kWh': 20, '40 kWh': 40},
          ),
        },
      ),
    ],
  ),
  "Quyên góp": (
    subtitle: "Chọn chương trình để đóng góp bằng số dư thử nghiệm.",
    services: [
      ServiceCategoryItem(
        label: 'Hỗ trợ trẻ em',
        icon: Icons.child_care,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Bữa ăn học đường', amount: 20000),
            (name: 'Dụng cụ học tập', amount: 100000),
            (name: 'Sách cho trẻ em · 30.000 đ', amount: 30000),
            (name: 'Sách cho trẻ em · 60.000 đ', amount: 60000),
            (name: 'Sách cho trẻ em · 150.000 đ', amount: 150000),
            (name: 'Áo ấm · 80.000 đ', amount: 80000),
            (name: 'Áo ấm · 160.000 đ', amount: 160000),
            (name: 'Áo ấm · 400.000 đ', amount: 400000),
            (name: 'Sữa học đường · 25.000 đ', amount: 25000),
            (name: 'Sữa học đường · 50.000 đ', amount: 50000),
            (name: 'Sữa học đường · 125.000 đ', amount: 125000),
            (name: 'Ba lô đến trường · 70.000 đ', amount: 70000),
            (name: 'Ba lô đến trường · 140.000 đ', amount: 140000),
            (name: 'Ba lô đến trường · 350.000 đ', amount: 350000),
            (name: 'Học bổng · 100.000 đ', amount: 100000),
            (name: 'Học bổng · 200.000 đ', amount: 200000),
            (name: 'Học bổng · 500.000 đ', amount: 500000),
            (name: 'Bữa sáng · 15.000 đ', amount: 15000),
            (name: 'Bữa sáng · 30.000 đ', amount: 30000),
            (name: 'Bữa sáng · 75.000 đ', amount: 75000),
          ],
          "UNICEF": _variants(
            {
              'Nước sạch học đường': 25000,
              'Dinh dưỡng trẻ em': 35000,
              'Sách đến trường': 45000,
              'Chăm sóc sơ sinh': 80000,
              'Góc vui chơi': 60000,
            },
            {'1 phần': 1, '2 phần': 2, '5 phần': 5, '10 phần': 10},
          ),
          "Save the Children": _variants(
            {
              'Bữa trưa vùng cao': 25000,
              'Đồng phục mới': 100000,
              'Đèn học': 65000,
              'Chăn ấm cho trẻ': 85000,
              'Giày đến lớp': 75000,
            },
            {'1 phần': 1, '2 phần': 2, '5 phần': 5, '10 phần': 10},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Cứu trợ thiên tai',
        icon: Icons.warning,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Nước sạch', amount: 30000),
            (name: 'Nhu yếu phẩm', amount: 150000),
            (name: 'Lương thực · 50.000 đ', amount: 50000),
            (name: 'Lương thực · 100.000 đ', amount: 100000),
            (name: 'Lương thực · 250.000 đ', amount: 250000),
            (name: 'Chăn ấm · 80.000 đ', amount: 80000),
            (name: 'Chăn ấm · 160.000 đ', amount: 160000),
            (name: 'Chăn ấm · 400.000 đ', amount: 400000),
            (name: 'Đèn pin · 30.000 đ', amount: 30000),
            (name: 'Đèn pin · 60.000 đ', amount: 60000),
            (name: 'Đèn pin · 150.000 đ', amount: 150000),
            (name: 'Áo phao · 90.000 đ', amount: 90000),
            (name: 'Áo phao · 180.000 đ', amount: 180000),
            (name: 'Áo phao · 450.000 đ', amount: 450000),
            (name: 'Bộ vệ sinh · 40.000 đ', amount: 40000),
            (name: 'Bộ vệ sinh · 80.000 đ', amount: 80000),
            (name: 'Bộ vệ sinh · 200.000 đ', amount: 200000),
            (name: 'Sửa nhà sau bão · 100.000 đ', amount: 100000),
            (name: 'Sửa nhà sau bão · 200.000 đ', amount: 200000),
            (name: 'Sửa nhà sau bão · 500.000 đ', amount: 500000),
          ],
          "Hội Chữ thập đỏ Việt Nam": _variants(
            {
              'Gạo cứu trợ': 60000,
              'Màn chống muỗi': 75000,
              'Áo mưa': 35000,
              'Bếp dã chiến': 120000,
              'Bình lọc nước': 150000,
            },
            {'1 phần': 1, '2 phần': 2, '5 phần': 5, '10 phần': 10},
          ),
          "IFRC": _variants(
            {
              'Lều tạm': 200000,
              'Túi khẩn cấp': 90000,
              'Thùng chứa nước': 55000,
              'Đèn năng lượng mặt trời': 110000,
              'Bạt che mưa': 70000,
            },
            {'1 phần': 1, '2 phần': 2, '5 phần': 5, '10 phần': 10},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Y tế cộng đồng',
        icon: Icons.favorite_border,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Vật tư y tế', amount: 50000),
            (name: 'Hỗ trợ khám bệnh', amount: 100000),
            (name: 'Xe cấp cứu · 100.000 đ', amount: 100000),
            (name: 'Xe cấp cứu · 200.000 đ', amount: 200000),
            (name: 'Xe cấp cứu · 500.000 đ', amount: 500000),
            (name: 'Bữa ăn bệnh viện · 20.000 đ', amount: 20000),
            (name: 'Bữa ăn bệnh viện · 40.000 đ', amount: 40000),
            (name: 'Bữa ăn bệnh viện · 100.000 đ', amount: 100000),
            (name: 'Hiến máu · 30.000 đ', amount: 30000),
            (name: 'Hiến máu · 60.000 đ', amount: 60000),
            (name: 'Hiến máu · 150.000 đ', amount: 150000),
            (name: 'Tủ thuốc vùng cao · 50.000 đ', amount: 50000),
            (name: 'Tủ thuốc vùng cao · 100.000 đ', amount: 100000),
            (name: 'Tủ thuốc vùng cao · 250.000 đ', amount: 250000),
            (name: 'Chăm sóc người già · 70.000 đ', amount: 70000),
            (name: 'Chăm sóc người già · 140.000 đ', amount: 140000),
            (name: 'Chăm sóc người già · 350.000 đ', amount: 350000),
            (name: 'Quỹ bệnh nhi · 80.000 đ', amount: 80000),
            (name: 'Quỹ bệnh nhi · 160.000 đ', amount: 160000),
            (name: 'Quỹ bệnh nhi · 400.000 đ', amount: 400000),
          ],
          "UNICEF": _variants(
            {
              'Dinh dưỡng học đường': 30000,
              'Chăm sóc mẹ và bé': 70000,
              'Hỗ trợ trạm y tế': 50000,
              'Vệ sinh trường học': 40000,
              'Chăm sóc trẻ vùng xa': 80000,
            },
            {'1 suất': 1, '2 suất': 2, '5 suất': 5, '10 suất': 10},
          ),
          "Hội Chữ thập đỏ Việt Nam": _variants(
            {
              'Bữa cơm bệnh nhân': 25000,
              'Xe đưa đón bệnh nhân': 100000,
              'Ngày hội hiến máu': 45000,
              'Túi sơ cứu': 60000,
              'Khám mắt cộng đồng': 90000,
            },
            {'1 suất': 1, '2 suất': 2, '5 suất': 5, '10 suất': 10},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Bảo vệ môi trường',
        icon: Icons.eco,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Trồng cây', amount: 25000),
            (name: 'Làm sạch bờ biển', amount: 75000),
            (name: 'Thu gom rác · 20.000 đ', amount: 20000),
            (name: 'Thu gom rác · 40.000 đ', amount: 40000),
            (name: 'Thu gom rác · 100.000 đ', amount: 100000),
            (name: 'Phục hồi rừng · 50.000 đ', amount: 50000),
            (name: 'Phục hồi rừng · 100.000 đ', amount: 100000),
            (name: 'Phục hồi rừng · 250.000 đ', amount: 250000),
            (name: 'Bảo vệ động vật · 40.000 đ', amount: 40000),
            (name: 'Bảo vệ động vật · 80.000 đ', amount: 80000),
            (name: 'Bảo vệ động vật · 200.000 đ', amount: 200000),
            (name: 'Tái chế nhựa · 30.000 đ', amount: 30000),
            (name: 'Tái chế nhựa · 60.000 đ', amount: 60000),
            (name: 'Tái chế nhựa · 150.000 đ', amount: 150000),
            (name: 'Làm sạch sông · 60.000 đ', amount: 60000),
            (name: 'Làm sạch sông · 120.000 đ', amount: 120000),
            (name: 'Làm sạch sông · 300.000 đ', amount: 300000),
            (name: 'Bảo tồn san hô · 90.000 đ', amount: 90000),
            (name: 'Bảo tồn san hô · 180.000 đ', amount: 180000),
            (name: 'Bảo tồn san hô · 450.000 đ', amount: 450000),
          ],
          "WWF": _variants(
            {
              'Bảo vệ rùa biển': 45000,
              'Bảo tồn voi': 65000,
              'Rừng ngập mặn': 35000,
              'Bảo vệ đất ngập nước': 50000,
              'Bảo tồn sao la': 75000,
            },
            {'1 phần': 1, '2 phần': 2, '5 phần': 5, '10 phần': 10},
          ),
          "Greenpeace": _variants(
            {
              'Giảm rác nhựa': 25000,
              'Năng lượng sạch': 80000,
              'Bảo vệ đại dương': 60000,
              'Không khí sạch': 55000,
              'Bảo vệ rừng nhiệt đới': 70000,
            },
            {'1 phần': 1, '2 phần': 2, '5 phần': 5, '10 phần': 10},
          ),
        },
      ),
    ],
  ),
  "Dịch vụ số": (
    subtitle: "Chọn dịch vụ số hoặc gói thuê bao.",
    services: [
      ServiceCategoryItem(
        label: 'Lưu trữ đám mây',
        icon: Icons.cloud_queue,
        packagesByProvider: {
          'AnPay': const [
            (name: '100 GB trong 1 tháng', amount: 29000),
            (name: '1 TB trong 1 tháng', amount: 99000),
            (name: '50 GB · 1 tháng', amount: 15000),
            (name: '50 GB · 6 tháng', amount: 75000),
            (name: '50 GB · 12 tháng', amount: 135000),
            (name: '200 GB · 1 tháng', amount: 39000),
            (name: '200 GB · 6 tháng', amount: 195000),
            (name: '200 GB · 12 tháng', amount: 351000),
            (name: '500 GB · 1 tháng', amount: 65000),
            (name: '500 GB · 6 tháng', amount: 325000),
            (name: '500 GB · 12 tháng', amount: 585000),
            (name: '2 TB · 1 tháng', amount: 149000),
            (name: '2 TB · 6 tháng', amount: 745000),
            (name: '2 TB · 12 tháng', amount: 1341000),
            (name: '5 TB · 1 tháng', amount: 299000),
            (name: '5 TB · 6 tháng', amount: 1495000),
            (name: '5 TB · 12 tháng', amount: 2691000),
            (name: '10 TB · 1 tháng', amount: 499000),
            (name: '10 TB · 6 tháng', amount: 2495000),
            (name: '10 TB · 12 tháng', amount: 4491000),
          ],
          "Dropbox": _variants(
            {
              'Plus 2 TB': 125000,
              'Family 2 TB': 195000,
              'Professional 3 TB': 225000,
              'Standard 5 TB': 345000,
              'Advanced 15 TB': 550000,
            },
            {'1 tháng': 1, '3 tháng': 2.8, '6 tháng': 5, '12 tháng': 9},
          ),
          "Microsoft": _variants(
            {
              'OneDrive 100 GB': 39000,
              'OneDrive 1 TB': 129000,
              'OneDrive Family 6 TB': 210000,
              'OneDrive Business 1 TB': 165000,
              'OneDrive Business 5 TB': 320000,
            },
            {'1 tháng': 1, '3 tháng': 2.8, '6 tháng': 5, '12 tháng': 9},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Phần mềm',
        icon: Icons.apps,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Bản quyền 1 tháng', amount: 49000),
            (name: 'Bản quyền 3 tháng', amount: 129000),
            (name: 'Văn phòng · 1 tháng', amount: 59000),
            (name: 'Văn phòng · 3 tháng', amount: 148000),
            (name: 'Văn phòng · 12 tháng', amount: 531000),
            (name: 'Chỉnh sửa ảnh · 1 tháng', amount: 69000),
            (name: 'Chỉnh sửa ảnh · 3 tháng', amount: 173000),
            (name: 'Chỉnh sửa ảnh · 12 tháng', amount: 621000),
            (name: 'Dựng video · 1 tháng', amount: 89000),
            (name: 'Dựng video · 3 tháng', amount: 223000),
            (name: 'Dựng video · 12 tháng', amount: 801000),
            (name: 'Quản lý công việc · 1 tháng', amount: 39000),
            (name: 'Quản lý công việc · 3 tháng', amount: 98000),
            (name: 'Quản lý công việc · 12 tháng', amount: 351000),
            (name: 'Diệt virus · 1 tháng', amount: 45000),
            (name: 'Diệt virus · 3 tháng', amount: 113000),
            (name: 'Diệt virus · 12 tháng', amount: 405000),
            (name: 'Họp trực tuyến · 1 tháng', amount: 79000),
            (name: 'Họp trực tuyến · 3 tháng', amount: 198000),
            (name: 'Họp trực tuyến · 12 tháng', amount: 711000),
          ],
          "Microsoft": _variants(
            {
              'Microsoft 365 Personal': 119000,
              'Microsoft 365 Family': 179000,
              'Teams': 69000,
              'Visio': 99000,
              'Project': 149000,
            },
            {'1 tháng': 1, '3 tháng': 2.8, '6 tháng': 5, '12 tháng': 9},
          ),
          "FPT Telecom": _variants(
            {
              'Bảo mật thiết bị': 39000,
              'Quản lý bán hàng': 89000,
              'Họp trực tuyến HD': 99000,
              'Quản lý camera': 55000,
              'Sao lưu tự động': 49000,
            },
            {'1 tháng': 1, '3 tháng': 2.8, '6 tháng': 5, '12 tháng': 9},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Tên miền & Hosting',
        icon: Icons.language,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Tên miền 1 năm', amount: 199000),
            (name: 'Hosting 1 tháng', amount: 79000),
            (name: 'Tên miền .vn · 1 năm', amount: 350000),
            (name: 'Tên miền .vn · 2 năm', amount: 665000),
            (name: 'Tên miền .vn · 3 năm', amount: 945000),
            (name: 'Tên miền .com · 1 năm', amount: 250000),
            (name: 'Tên miền .com · 2 năm', amount: 475000),
            (name: 'Tên miền .com · 3 năm', amount: 675000),
            (name: 'Tên miền .net · 1 năm', amount: 280000),
            (name: 'Tên miền .net · 2 năm', amount: 532000),
            (name: 'Tên miền .net · 3 năm', amount: 756000),
            (name: 'Hosting cá nhân · 1 năm', amount: 590000),
            (name: 'Hosting cá nhân · 2 năm', amount: 1121000),
            (name: 'Hosting cá nhân · 3 năm', amount: 1593000),
            (name: 'Hosting doanh nghiệp · 1 năm', amount: 990000),
            (name: 'Hosting doanh nghiệp · 2 năm', amount: 1881000),
            (name: 'Hosting doanh nghiệp · 3 năm', amount: 2673000),
            (name: 'Hosting WordPress · 1 năm', amount: 790000),
            (name: 'Hosting WordPress · 2 năm', amount: 1501000),
            (name: 'Hosting WordPress · 3 năm', amount: 2133000),
          ],
          "Viettel": _variants(
            {
              'Tên miền .com.vn': 290000,
              'Tên miền .org.vn': 250000,
              'Hosting Linux': 650000,
              'Hosting Windows': 790000,
              'Máy chủ ảo': 1200000,
            },
            {'1 năm': 1, '2 năm': 1.9, '3 năm': 2.7, '5 năm': 4},
          ),
          "FPT Telecom": _variants(
            {
              'Tên miền .edu.vn': 230000,
              'Tên miền .info': 260000,
              'Hosting web': 550000,
              'Hosting SSD': 890000,
              'Hosting thương mại điện tử': 990000,
            },
            {'1 năm': 1, '2 năm': 1.9, '3 năm': 2.7, '5 năm': 4},
          ),
        },
      ),
      ServiceCategoryItem(
        label: 'Chữ ký số',
        icon: Icons.edit,
        packagesByProvider: {
          'AnPay': const [
            (name: 'Gói cá nhân 1 năm', amount: 150000),
            (name: 'Gói doanh nghiệp 1 năm', amount: 450000),
            (name: 'Cá nhân từ xa · 1 năm', amount: 180000),
            (name: 'Cá nhân từ xa · 2 năm', amount: 324000),
            (name: 'Cá nhân từ xa · 3 năm', amount: 450000),
            (name: 'Cá nhân USB · 1 năm', amount: 250000),
            (name: 'Cá nhân USB · 2 năm', amount: 450000),
            (name: 'Cá nhân USB · 3 năm', amount: 625000),
            (name: 'Hộ kinh doanh · 1 năm', amount: 320000),
            (name: 'Hộ kinh doanh · 2 năm', amount: 576000),
            (name: 'Hộ kinh doanh · 3 năm', amount: 800000),
            (name: 'Tổ chức từ xa · 1 năm', amount: 490000),
            (name: 'Tổ chức từ xa · 2 năm', amount: 882000),
            (name: 'Tổ chức từ xa · 3 năm', amount: 1225000),
            (name: 'Tổ chức USB · 1 năm', amount: 550000),
            (name: 'Tổ chức USB · 2 năm', amount: 990000),
            (name: 'Tổ chức USB · 3 năm', amount: 1375000),
            (name: 'Đại lý thuế · 1 năm', amount: 650000),
            (name: 'Đại lý thuế · 2 năm', amount: 1170000),
            (name: 'Đại lý thuế · 3 năm', amount: 1625000),
          ],
          "Viettel": _variants(
            {
              'Viettel-CA cá nhân': 175000,
              'Viettel-CA tổ chức': 430000,
              'MySign cá nhân': 195000,
              'MySign doanh nghiệp': 480000,
              'MySign hộ kinh doanh': 350000,
            },
            {'1 năm': 1, '2 năm': 1.8, '3 năm': 2.5, '4 năm': 3.2},
          ),
          "VNPT": _variants(
            {
              'VNPT-CA cá nhân': 165000,
              'VNPT-CA doanh nghiệp': 440000,
              'SmartCA cá nhân': 185000,
              'SmartCA tổ chức': 470000,
              'SmartCA hộ kinh doanh': 330000,
            },
            {'1 năm': 1, '2 năm': 1.8, '3 năm': 2.5, '4 năm': 3.2},
          ),
        },
      ),
    ],
  ),
};

class ServiceCategoryItem {
  final String label;
  final IconData icon;
  final Map<String, List<ServiceOption>> packagesByProvider;
  Iterable<String> get providers => packagesByProvider.keys;
  final bool isToll;

  const ServiceCategoryItem({
    required this.label,
    required this.icon,
    required this.packagesByProvider,
  }) : isToll = false;

  const ServiceCategoryItem.toll()
    : label = 'Thu phí không dừng',
      icon = Icons.toll,
      packagesByProvider = const {},
      isToll = true;

  Widget screen() =>
      isToll ? const TollServiceScreen() : _ServiceOptions(service: this);
}

class _ServiceOptions extends StatefulWidget {
  const _ServiceOptions({required this.service});
  final ServiceCategoryItem service;

  @override
  State<_ServiceOptions> createState() => _ServiceOptionsState();
}

class _ServiceOptionsState extends State<_ServiceOptions> {
  ServiceCategoryItem get service => widget.service;
  late String _provider = service.providers.first;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(service.label)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ProviderDropdown(
              label: 'Chọn nhà cung cấp',
              providers: service.providers,
              value: _provider,
              onSelected: (value) => setState(() => _provider = value),
            ),
            const SizedBox(height: 16),
            const Text(
              'Chọn một phương án để xem chi tiết thanh toán. Giá và dịch vụ chỉ dùng để mô phỏng.',
            ),
            const SizedBox(height: 12),
            for (final option in service.packagesByProvider[_provider]!)
              Card(
                color: Theme.of(context).colorScheme.surfaceContainerLowest,
                elevation: 0,
                child: ListTile(
                  titleAlignment: ListTileTitleAlignment.center,
                  leading: Icon(
                    service.icon,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(option.name),
                  subtitle: Text(formatWalletAmount(option.amount)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final completed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DemoUtilityCheckoutScreen(
                          service: '${service.label} · ${option.name}',
                          provider: _provider,
                          amount: option.amount,
                        ),
                      ),
                    );
                    if (completed == true && context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ServiceCategoryScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<ServiceCategoryItem> services;

  const ServiceCategoryScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.services,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.grid_view_rounded, color: colors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    subtitle,
                    style: const TextStyle(fontSize: 14, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Chọn dịch vụ',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: services.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.08,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final service = services[index];
              return Material(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(builder: (_) => service.screen()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: colors.primaryContainer,
                          child: Icon(
                            service.icon,
                            color: colors.primary,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          service.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
