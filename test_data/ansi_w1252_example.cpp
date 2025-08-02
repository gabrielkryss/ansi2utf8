// File: ansi_w1252_example.cpp
// Description: C++ source file with Windows-1252 encoded characters for testing

#include <iostream>
#include <string>

namespace demo {

class Greeter {
public:
  Greeter(const std::string &name) : name_(name) {}

  void greet() const {
    // Accented characters in comment: à, é, î, ö, ü, ñ, ç
    std::cout << "Bonjour, " << name_ << "! Ça va?" << std::endl;
    std::cout << "¡Hola, " << name_ << "! ¿Cómo estás?" << std::endl;
    std::cout << "Grüß dich, " << name_ << "! Wie geht’s?" << std::endl;
    std::cout << "© 2025 Demo Corp – All rights reserved." << std::endl;
  }

private:
  std::string name_;
};

template <typename T> void print_value(const T &value) {
  std::cout << "Value: " << value << std::endl;
}

} // namespace demo

int main() {
  demo::Greeter greeter("André");
  greeter.greet();

  demo::print_value(42);
  demo::print_value("Piñata");

  // String with escape sequences and special characters
  std::string s = "Résumé: naïve façade – déjà vu\n";
  std::cout << s;

  return 0;
}
