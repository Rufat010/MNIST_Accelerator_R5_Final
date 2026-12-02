-- Generated from the original ROMs by scripts/generate_r5_golden.py.
package r5_golden_pkg is
    type int_vector is array (natural range <>) of integer;
    constant GOLD_H : int_vector(0 to 63) := (
        435, 236, 205, 233, 81, 105, 415, 144,
        405, 0, 0, 64, 492, 0, 0, 21,
        0, 110, 0, 107, 221, 61, 156, 452,
        121, 0, 0, 440, 0, 0, 127, 218,
        33, 27, 0, 237, 673, 480, 0, 280,
        0, 119, 177, 362, 144, 249, 9, 47,
        0, 489, 0, 384, 0, 677, 270, 363,
        274, 430, 365, 0, 147, 547, 221, 23
    );
    constant GOLD_Z : int_vector(0 to 9) := (
        -58931, -172892, -15305, -10076, -117444, -59823, -173423, 105257,
        -51217, -46554
    );
    constant GOLD_PRED : int_vector(0 to 15) := (
        7, 2, 1, 0, 4, 1, 4, 9,
        5, 9, 0, 6, 9, 0, 1, 5
    );
end package;
