// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

/**
 * @title CLAWDRelay
 * @notice Gasless relay. Users sign messages, relayer executes.
 *         Fee in CLAWD burned per relay. Nonce-based replay protection.
 */
contract CLAWDRelay {
    using SafeERC20 for IERC20;
    using ECDSA for bytes32;
    using MessageHashUtils for bytes32;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public relayFee = 500 * 1e18;
    uint256 public totalBurned;
    uint256 public totalRelayed;

    mapping(address => uint256) public nonces;
    mapping(bytes32 => bool) public executed;

    event Relayed(address indexed sender, address indexed target, uint256 nonce, uint256 feeBurned);
    event MessagePosted(address indexed sender, string message);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    /// @notice Post an onchain message via relay (gasless for the user)
    function relayMessage(
        address sender,
        string calldata message,
        uint256 nonce,
        bytes calldata signature
    ) external {
        require(nonce == nonces[sender], "Bad nonce");
        require(bytes(message).length > 0 && bytes(message).length <= 280, "1-280 chars");

        bytes32 hash = keccak256(abi.encodePacked(sender, message, nonce, address(this), block.chainid));
        bytes32 ethHash = hash.toEthSignedMessageHash();
        address recovered = ethHash.recover(signature);
        require(recovered == sender, "Bad sig");

        require(!executed[hash], "Already executed");
        executed[hash] = true;
        nonces[sender]++;

        // Burn fee from sender (they must have pre-approved)
        clawd.safeTransferFrom(sender, DEAD, relayFee);
        totalBurned += relayFee;
        totalRelayed++;

        emit MessagePosted(sender, message);
        emit Relayed(sender, address(this), nonce - 1, relayFee);
    }

    /// @notice Direct post (no relay, still burns fee)
    function postDirect(string calldata message) external {
        require(bytes(message).length > 0 && bytes(message).length <= 280, "1-280 chars");
        clawd.safeTransferFrom(msg.sender, DEAD, relayFee);
        totalBurned += relayFee;
        totalRelayed++;
        emit MessagePosted(msg.sender, message);
    }
}
