//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDRelay } from "./DeployCLAWDRelay.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDRelay d = new DeployCLAWDRelay(); d.run(); }
}
