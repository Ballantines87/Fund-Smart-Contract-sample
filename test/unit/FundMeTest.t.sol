// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test, console} from "../../lib/forge-std/src/Test.sol";
import {FundMe} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";

contract FundMeTest is Test {
    address USER = makeAddr("Paul");
    uint256 STARTING_BALANCE = 10 ether; // 10000000000000000000000
    uint256 SENT_VALUE = 0.1 ether; // 100000000000000000
    uint256 constant GAS_PRICE = 1;

    FundMe fundMe;

    function setUp() external {
        DeployFundMe deployFundMe = new DeployFundMe();
        fundMe = deployFundMe.run();
        vm.deal(USER, STARTING_BALANCE); // give this user 10 ETH
    }

    function testMinimumDollarIsFive() public view {
        assertEq(fundMe.MINIMUM_USD(), 5e18, "Minimum USD should be 5 USD");
    }

    function testOwnerIsMsgSender() public view {
        assertEq(
            fundMe.getOwner(),
            msg.sender,
            "Owner should be the contract deployer"
        );
    }

    function testPriceFeedVersionIsAccurate() public view {
        if (block.chainid == 11155111) {
            uint256 version = fundMe.getVersion();
            assertEq(version, 4);
        } else if (block.chainid == 1) {
            uint256 version = fundMe.getVersion();
            assertEq(version, 6);
        }
    }

    modifier funded() {
        vm.prank(USER);
        fundMe.fund{value: SENT_VALUE}();
        _;
    }

    function testFundFailsWithoutEnoughEth() public {
        vm.expectRevert(); // need to send more ETH
        fundMe.fund{value: 1}(); // sending less than 5 USD
    }

    function testFundWorksAndUpdatesFundedDataStructures() public funded {
        vm.stopPrank(); // stop pretending to be msg.sender
        assertEq(
            fundMe.getAddressToAmountFunded(USER),
            SENT_VALUE,
            "Amount funded should be 5 ETH"
        );
    }

    function testAddsFunderToArrayOfFunders() public funded {
        address funder = fundMe.getFunder(0);
        assertEq(funder, USER, "Funder should be the user who funded");
    }

    function testOnlyOwnerCanWithdrawAllFundsFromContract() public funded {
        vm.prank(USER);
        vm.expectRevert("FundMe__NotOwner()");
        fundMe.withdraw(); // USER tries to withdraw, but should fail
    }

    function testWithdrawSuccessfullyWithASingleFunder() public funded {
        console.log(
            "Contract balance BEFORE withdraw:",
            address(fundMe).balance
        );
        vm.prank(fundMe.getOwner());
        fundMe.withdraw(); // USER tries to withdraw, but should fail
        console.log(
            "Contract balance AFTER withdraw:",
            address(fundMe).balance
        );
        assertEq(
            fundMe.getAddressToAmountFunded(USER),
            0,
            "Amount funded should be reset to 0"
        );
    }

    function testWithdrawSuccessfullyWithMultipleFunders() public funded {
        uint256 numberOfFunders = 10;
        uint256 startingFunderIndex = 2;

        for (uint i = startingFunderIndex; i < numberOfFunders; i++) {
            hoax(address(uint160(i)), SENT_VALUE); // create a new funder address with SENT_VALUE
            fundMe.fund{value: SENT_VALUE}();
            console.log(
                "Fund %s funded with %balance",
                address(uint160(i)),
                SENT_VALUE
            );
        }

        console.log(
            "Contract's balance BEFORE calling withdraw",
            address(fundMe).balance
        );

        uint256 gasStart = gasleft();
        vm.txGasPrice(GAS_PRICE);
        vm.prank(fundMe.getOwner());
        fundMe.withdraw(); // Owner withdraws all funds
        console.log(
            "Contract's balance AFTER calling withdraw",
            address(fundMe).balance
        );
        uint256 gasEnd = gasleft();
        uint256 gasUsed = (gasStart - gasEnd) * tx.gasprice;
        console.log("Gas used for withdraw:", gasUsed);

        assertEq(
            address(fundMe).balance,
            0,
            "Contract balance should be 0 after withdraw"
        );
    }

    function testWithdrawSuccessfullyWithMultipleFundersCheaper()
        public
        funded
    {
        uint256 numberOfFunders = 10;
        uint256 startingFunderIndex = 2;

        for (uint i = startingFunderIndex; i < numberOfFunders; i++) {
            hoax(address(uint160(i)), SENT_VALUE); // create a new funder address with SENT_VALUE
            fundMe.fund{value: SENT_VALUE}();
            console.log(
                "Fund %s funded with %balance",
                address(uint160(i)),
                SENT_VALUE
            );
        }

        console.log(
            "Contract's balance BEFORE calling withdraw",
            address(fundMe).balance
        );

        uint256 gasStart = gasleft();
        vm.txGasPrice(GAS_PRICE);
        vm.prank(fundMe.getOwner());
        fundMe.cheaperWithdraw(); // Owner withdraws all funds
        console.log(
            "Contract's balance AFTER calling withdraw",
            address(fundMe).balance
        );
        uint256 gasEnd = gasleft();
        uint256 gasUsed = (gasStart - gasEnd) * tx.gasprice;
        console.log("Gas used for withdraw:", gasUsed);

        assertEq(
            address(fundMe).balance,
            0,
            "Contract balance should be 0 after withdraw"
        );
    }
}
