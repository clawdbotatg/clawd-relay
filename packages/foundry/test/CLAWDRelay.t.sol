// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDRelay.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDRelayTest is Test {
    CLAWDRelay public relay;
    MockCLAWD public clawd;
    address alice = address(0xA11CE);
    address relayer = address(0xBEEF);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant FEE = 500 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        relay = new CLAWDRelay(address(clawd));
        clawd.transfer(alice, 1e24);
        vm.prank(alice); clawd.approve(address(relay), type(uint256).max);
    }

    function test_PostDirect() public {
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); relay.postDirect("Hello onchain!");
        assertEq(clawd.balanceOf(DEAD), deadBefore + FEE);
        assertEq(relay.totalRelayed(), 1);
    }

    function test_PostDirectBurns() public {
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); relay.postDirect("Msg");
        assertEq(relay.totalBurned(), FEE);
        assertEq(clawd.balanceOf(DEAD), deadBefore + FEE);
    }

    function test_RevertEmptyMessage() public {
        vm.prank(alice);
        vm.expectRevert(bytes("1-280 chars"));
        relay.postDirect("");
    }

    function test_RevertLongMessage() public {
        bytes memory long = new bytes(281);
        for (uint i = 0; i < 281; i++) long[i] = "A";
        vm.prank(alice);
        vm.expectRevert(bytes("1-280 chars"));
        relay.postDirect(string(long));
    }

    function test_Nonces() public {
        assertEq(relay.nonces(alice), 0);
    }

    function test_Stats() public {
        vm.prank(alice); relay.postDirect("A");
        vm.prank(alice); relay.postDirect("B");
        assertEq(relay.totalRelayed(), 2);
        assertEq(relay.totalBurned(), FEE * 2);
    }
}
