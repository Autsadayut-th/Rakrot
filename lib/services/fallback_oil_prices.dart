class FallbackOilPrices {
  static const Map<String, double> prices = {
    'ดีเซล ซูเปอร์พาวเวอร์': 43.44,
    'ดีเซล B7': 30.94,
    'เบนซิน': 40.14,
    'แก๊สโซฮอล์ 95 (ซูเปอร์พาวเวอร์)': 40.04,
    'แก๊สโซฮอล์ 95': 31.85,
    'แก๊สโซฮอล์ 91': 31.48,
    'แก๊สโซฮอล์ E20': 29.64,
    'แก๊สโซฮอล์ E85': 27.59,
  };

  static double getPrice(String type) {
    return prices[type] ?? 0.0;
  }
}
