// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";

import "../src/Daruma.sol";

contract DarumaTest is Test {
    Daruma public daruma;

    function setUp() public {
        daruma = new Daruma();
        daruma.setNumber(0);
    }

    function testIncrement() public {
        daruma.increment();
        assertEq(daruma.number(), 1);
    }

    function testSetNumber(uint256 x) public {
        daruma.setNumber(x);
        assertEq(daruma.number(), x);
    }
}
