@echo off
sqlcmd -S localhost\MSSQL2022 -E -C -b -f 65001 -d FitLifeHub -i "D:\Downloads\FitLifeHub_Database_Project\tests\Functional\Test_sp_DieuChuyenNV_Fresh.sql" -o "C:\temp\test_output.txt" 2>&1
type C:\temp\test_output.txt