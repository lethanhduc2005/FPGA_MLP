library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package mlp_test_vector_pkg is

    type pixel_array_t is array (0 to 63)
        of signed(7 downto 0);

    constant TEST_PIXELS : pixel_array_t := (
        0 => to_signed(0, 8),
        1 => to_signed(0, 8),
        2 => to_signed(64, 8),
        3 => to_signed(95, 8),
        4 => to_signed(111, 8),
        5 => to_signed(95, 8),
        6 => to_signed(24, 8),
        7 => to_signed(0, 8),
        8 => to_signed(0, 8),
        9 => to_signed(0, 8),
        10 => to_signed(95, 8),
        11 => to_signed(40, 8),
        12 => to_signed(0, 8),
        13 => to_signed(24, 8),
        14 => to_signed(0, 8),
        15 => to_signed(0, 8),
        16 => to_signed(0, 8),
        17 => to_signed(0, 8),
        18 => to_signed(127, 8),
        19 => to_signed(16, 8),
        20 => to_signed(32, 8),
        21 => to_signed(8, 8),
        22 => to_signed(0, 8),
        23 => to_signed(0, 8),
        24 => to_signed(0, 8),
        25 => to_signed(32, 8),
        26 => to_signed(127, 8),
        27 => to_signed(111, 8),
        28 => to_signed(95, 8),
        29 => to_signed(119, 8),
        30 => to_signed(32, 8),
        31 => to_signed(0, 8),
        32 => to_signed(0, 8),
        33 => to_signed(0, 8),
        34 => to_signed(32, 8),
        35 => to_signed(0, 8),
        36 => to_signed(0, 8),
        37 => to_signed(64, 8),
        38 => to_signed(64, 8),
        39 => to_signed(0, 8),
        40 => to_signed(0, 8),
        41 => to_signed(8, 8),
        42 => to_signed(0, 8),
        43 => to_signed(0, 8),
        44 => to_signed(0, 8),
        45 => to_signed(87, 8),
        46 => to_signed(40, 8),
        47 => to_signed(0, 8),
        48 => to_signed(0, 8),
        49 => to_signed(48, 8),
        50 => to_signed(111, 8),
        51 => to_signed(8, 8),
        52 => to_signed(16, 8),
        53 => to_signed(119, 8),
        54 => to_signed(8, 8),
        55 => to_signed(0, 8),
        56 => to_signed(0, 8),
        57 => to_signed(0, 8),
        58 => to_signed(64, 8),
        59 => to_signed(111, 8),
        60 => to_signed(127, 8),
        61 => to_signed(32, 8),
        62 => to_signed(0, 8),
        63 => to_signed(0, 8)
    );

    constant EXPECTED_LABEL : natural := 5;

    constant EXPECTED_PREDICTION : natural :=
        5;

    constant EXPECTED_MAX_LOGIT : integer :=
        6143;

end package mlp_test_vector_pkg;
