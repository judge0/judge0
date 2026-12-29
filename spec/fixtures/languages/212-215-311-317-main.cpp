#include <gtest/gtest.h>
#include <iostream>
#include <string>

TEST(Greeting, ReadsName) {
    std::string name;
    if (!std::getline(std::cin, name)) name = "world";
    ASSERT_FALSE(name.empty());
    std::cout << "hello, " << name << '\n';
}
