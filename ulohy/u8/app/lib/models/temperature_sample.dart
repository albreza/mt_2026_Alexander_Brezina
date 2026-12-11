// Jeden lokálny záznam teploty v °C s časom stiahnutia z API.
class TemperatureSample {
  const TemperatureSample(this.fetchedAt, this.celsius);
  final DateTime fetchedAt;
  final double celsius;
}
