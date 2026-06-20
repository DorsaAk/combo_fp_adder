//An adder for signed single precision (IEEE-754 standard) floating-point numbers, only using continuous assignmentss in Verilog

`timescale 1ns/1ns
`default_nettype none

module fp_adder( 
    input wire [31:0] a, 
    input wire [31:0] b, 
    output wire [31:0] s 
);

// ****************** Unpacking the S, E & F ******************

wire sign_1, sign_2;
wire [25:0] fraction_1, fraction_2;
wire [7:0] exponent_1, exponent_2;

assign sign_1 = a[31];
assign sign_2 = b[31];
assign exponent_1 = (a[30 : 23] == 0) ? 8'b0000_0001 : a[30 : 23]; 
assign exponent_2 = (b[30 : 23] == 0) ? 8'b0000_0001 : b[30 : 23];

assign fraction_1 = (a[30 : 23] == 0) ? {1'b0, a[22:0], 2'b00} : {1'b1, a[22:0], 2'b00};
assign fraction_2 = (b[30 : 23] == 0) ? {1'b0, b[22:0], 2'b00} : {1'b1, b[22:0], 2'b00};


// ********** Finding out which exponent is greater and assigning Exponent_Difference **********

wire [7:0] Exponent_Difference; //exponent ddifference is at most 253 which fits in eight bits
assign Exponent_Difference = (exponent_1 > exponent_2) ? exponent_1 - exponent_2 : exponent_2 - exponent_1;
//note that it's also possible that the exponent difference be zero

// Now we must put the fraction of number with smaller exponent on the left side of the big adder
// The fraction in question, still has 26 bits (23 bits originally, 
//and we added the hidden bit and two zeros for R and G earlier)
wire [25:0] fraction_for_bigger_exponent, fraction_for_smaller_exponent;
assign fraction_for_smaller_exponent = (exponent_1 > exponent_2) ? fraction_2 : fraction_1;
assign fraction_for_bigger_exponent = (exponent_1 > exponent_2) ? fraction_1 : fraction_2;

//recognizing with sign bit is for the greater one
wire sign_for_the_bigger_exp, sign_for_the_smaller_exp;
assign sign_for_the_bigger_exp = (exponent_1 > exponent_2) ? sign_1 : sign_2;
assign sign_for_the_smaller_exp = (exponent_1 > exponent_2) ? sign_2 : sign_1;


// *********************** Making the bigger one 28 bit **************************
// The number is already 26 bits
// We should concatenate 1'b0 from the left for S(OR)
// R, G and hidden bit have already been taken into account
// I don't do the sign-extension yet, as the number is yet in sign-mag form
// I just append a 0 from the left, so it's 28 bits yet, rather than 29
// This zero is concatenated from the left to avoid the potential error during representation conversion. Because the magnitude part in a sign-mag number is a positive one, 
// this won't affect the number, even if overflow does not occur
 
wire [27:0] bigger_28_bit;
assign bigger_28_bit = {1'b0, fraction_for_bigger_exponent, 1'b0}; 


// ********************* Shifting the smaller number by the Exponent Difference *************************
// the shifted number is again 26 bits

wire [25:0] Shifter_output;
assign Shifter_output = fraction_for_smaller_exponent >> Exponent_Difference;

// ***************** Assigning the Sticky bit for the smaller number ******************
// As a result of this shift to the right some bits may fall out. These bits determine the value of the sticky bit.
wire Sticky;
wire [25:0] sticky_determiners;
assign sticky_determiners = fraction_for_smaller_exponent << (26 - Exponent_Difference);
assign Sticky = |sticky_determiners;

/*
// ***************** Assigning the Sticky bit for the smaller number ******************
// Now from bit 33 to 8 (26 bits) are the ones we should keep
// Others determine the Sticky bit
// To find the Sticky, we separate these bits from the rest and use the 'bitwise OR operator'

wire [7:0] sticky_determiners;
assign sticky_determiners = Shifter_output[7:0];
wire Sticky;
assign Sticky = |sticky_determiners; // use bitwise OR to OR the bits of a wire together
*/

// ************************* Making the smaller one 28 bits *****************************
//The same as for the bigger one, I don't do the sign extension yet, I just appent a one-bit zero to the left

wire [27:0] smaller_28_bit;
assign smaller_28_bit = {1'b0, Shifter_output, Sticky};


// ************ Converting from Sign-Magnitude to Two's Complement and doing the Sign Extension ************
// While also handling the logic for Sign-Mag to Two's, we do a sign extension, so that the numbers will have 29 bits and overflow during the addition will be avoided

wire [28:0] twos_bigger_29_bit, twos_smaller_29_bit;
assign twos_bigger_29_bit = sign_for_the_bigger_exp ? {1'b1, (~(bigger_28_bit) + 1)} : {1'b0, bigger_28_bit};
assign twos_smaller_29_bit = sign_for_the_smaller_exp ? {1'b1, (~(smaller_28_bit) + 1)} : {1'b0, smaller_28_bit};


// *************** Now the Big Adder does its job *****************
// This is a signed, 29-bit adder
// We have done the sign extension before, so we don't care about the potential carry out
wire [28:0] big_adder_output; 
assign big_adder_output = twos_bigger_29_bit + twos_smaller_29_bit;


// ********** Coverting the output of the big adder from two's complement to sign-magnitude ***********
wire adder_result_sign;
assign adder_result_sign = big_adder_output[28] ? 1'b1 : 1'b0;

wire [28:0] adder_result_sign_mag;
assign adder_result_sign_mag = big_adder_output[28] ? (~(big_adder_output) + 1) : big_adder_output;


// ******************** Now we need to normalize the result ********************
// To simplify the process, we first shift the point one bit to the left (and make up in the exponent). 
//(This won't cause a problem even in cases of E = 254 or denormalized ones)

wire [29:0] one_bit_shift_result;
assign one_bit_shift_result = adder_result_sign_mag << 1;

wire [7:0] exp_after_one_bit_shift;
assign exp_after_one_bit_shift = (exponent_1 > exponent_2) ? exponent_1 + 1 : exponent_2 + 1;

// Now the resulting number may: 1. Not need a shift  2. Need a shift to the left by an arbitrary number of bits
wire [7:0] leading_one;
assign leading_one = one_bit_shift_result[29] ? 29 :
                     one_bit_shift_result[28] ? 28 :
                     one_bit_shift_result[27] ? 27 :
                     one_bit_shift_result[26] ? 26 :
                     one_bit_shift_result[25] ? 25 :
                     one_bit_shift_result[24] ? 24 :
                     one_bit_shift_result[23] ? 23 :
                     one_bit_shift_result[22] ? 22 :
                     one_bit_shift_result[21] ? 21 :
                     one_bit_shift_result[20] ? 20 :
                     one_bit_shift_result[19] ? 19 :
                     one_bit_shift_result[18] ? 18 :
                     one_bit_shift_result[17] ? 17 :
                     one_bit_shift_result[16] ? 16 :
                     one_bit_shift_result[15] ? 15 : 
                     one_bit_shift_result[14] ? 14 : 
                     one_bit_shift_result[13] ? 13 : 
                     one_bit_shift_result[12] ? 12 : 
                     one_bit_shift_result[11] ? 11 : 
                     one_bit_shift_result[10] ? 10 : 
                     one_bit_shift_result[9] ? 9 : 
                     one_bit_shift_result[8] ? 8 : 
                     one_bit_shift_result[7] ? 7 : 
                     one_bit_shift_result[6] ? 6 : 
                     one_bit_shift_result[5] ? 5 : 
                     one_bit_shift_result[4] ? 4 : 
                     one_bit_shift_result[3] ? 3 :
                     one_bit_shift_result[2] ? 2 :
                     one_bit_shift_result[1] ? 1 : 
                     one_bit_shift_result[0] ? 0 : 30 ;

wire signed [8:0] shift_amount;
assign shift_amount = exp_after_one_bit_shift - 9'sd29 + $signed(leading_one);

wire [7:0] exp_after_1st_normalization;
//assign exp_after_1st_normalization = (exp_after_one_bit_shift - 29 + leading_one >= 1) ? (exp_after_one_bit_shift - 29 + leading_one) : exp_after_one_bit_shift; 
//assign exp_after_1st_normalization = (shift_amount < 1 || leading_one == 30) ? 8'b0000_0001 : shift_amount[7:0];



//////////// When is it shift_amount[7:0] (exp_after_one_bit_shift - 29 + leading_one) and when exp_after_one_bit_shift - 28 + leading_one
//shift_amount[7:0]

assign exp_after_1st_normalization = (leading_one == 28) ? exp_after_one_bit_shift : ((shift_amount < 1 || leading_one == 30) ? 8'b0000_0001 : exp_after_one_bit_shift - 28 + leading_one) ;


wire [29:0] frst_normalz_result;
//assign frst_normalz_result = (exp_after_one_bit_shift - 29 + leading_one >= 1) ? one_bit_shift_result << (29 - leading_one) : one_bit_shift_result;
assign frst_normalz_result = (leading_one == 30) ? one_bit_shift_result : ((shift_amount >= 1) ? one_bit_shift_result << (29 - leading_one) : one_bit_shift_result << (exp_after_one_bit_shift)) ;

// *************************** Rounding (Nearest Even) ****************************
/*
wire [29:0] rounding_input;
assign rounding_input = frst_normalz_result;

// this must be 24 bits, one is the hidden 1 / 0 and 23 bits for the fraction
// from bit number 29 to 6 will make 24 bits
// bits 5, 4 and 3 are S, R, G based on which rounding must be done

wire [24:0] rounded_fraction;
assign rounded_fraction = (rounding_input[5] == 1 && rounding_input[4] == 0 && rounding_input[3] == 0) ? 

                                (rounding_input[6] == 0 ? rounding_input[29:6] : rounding_input[29:6] + 1) : 

                                ((rounding_input[5] == 1 && (rounding_input[4] || rounding_input[3])) ? rounding_input[29:6] + 1 : 
                                
                                rounding_input[29:6]);

*/

// here I do a one-bit 0 extend, because due to rounding, overflow may occur (which will then be fixed in the second normalization)
wire [30:0] rounding_input;
assign rounding_input = {1'b0, frst_normalz_result};

// this must be 25 bits, 1 bit is the extension above, next one is the hidden 1 / 0 and 23 bits for the fraction
// from bit number 30 to 6 will make 25 bits
// bits 5, 4 and 3 are S, R, G based on which rounding must be done

wire [24:0] rounded_fraction;
assign rounded_fraction = (rounding_input[5] == 1 && rounding_input[4] == 0 && rounding_input[3] == 0 && rounding_input[2] == 0) ? 

                                (rounding_input[6] == 0 ? rounding_input[30:6] : rounding_input[30:6] + 1) : 

                                ((rounding_input[5] == 1 && (rounding_input[4] || rounding_input[3] || rounding_input[2])) ? rounding_input[30:6] + 1 : 
                                
                                rounding_input[30:6]);


// ********************** Once again, normalization ************************
wire [7:0] exp_after_2nd_normalization;
assign exp_after_2nd_normalization = rounded_fraction[24] ? exp_after_1st_normalization + 1 : exp_after_1st_normalization ;
//this is the fraction with the hidden bit
wire [23:0] final_fraction_with_hidden;
assign final_fraction_with_hidden = rounded_fraction[24] ? rounded_fraction[24:1] : rounded_fraction[23:0];


// ************************ Now we must pack the number into a single 32-bit one *************************
//we must omit the first bit from final_fraction_with_hidden, as it is the hidden bit

//SEF
wire [31:0] s_temp;
wire [7:0] final_exp;
assign final_exp = (exp_after_2nd_normalization == 1 && final_fraction_with_hidden[23] == 0) ? 8'b0000_0000 : exp_after_2nd_normalization;
assign s_temp = {adder_result_sign, final_exp, final_fraction_with_hidden[22:0]};
assign s = s_temp;


endmodule