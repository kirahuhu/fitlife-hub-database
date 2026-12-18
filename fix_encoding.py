import sys
import re

with open(r'D:\Downloads\FitLifeHub_Database_Project\tests\Functional\Test_sp_DieuChuyenNV_Fresh.sql', 'r', encoding='utf-8') as f:
    content = f.read()

# Replace all instances
content = content.replace("N'Chinh'", "N'Chính'")
content = content.replace("N'Kiêm nhiệm'", "N'Kiêm nhiệm'")

with open('D:\\Downloads\\FitLifeHub_Database_Project\\tests\\Functional\\Test_sp_DieuChuyenNV_Fresh.sql', 'w', encoding='utf-8') as f:
    f.write(content)

print("Fixed encoding")