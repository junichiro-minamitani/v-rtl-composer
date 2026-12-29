-- VHDL test

library IEEE;
use IEEE.std_logic_1164.all;

entity test is
      generic(
  	WIDTH : integer range 0 to 15 := 0;
  	DEPTH : integer range 1 to 4  := 2
      );

    port(
	CLK	    : in  std_logic;
	RST, RSTB   : in  std_logic;
	data_in	    : in  std_logic(7 downto 0);
	data_out    : out std_logic(0 to 0)
    );

end test;


