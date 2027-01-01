import { expect } from "chai";
import { network } from "hardhat";

describe("DeploymentRegistry", function () {
  async function deployFixture() {
    const { ethers } = await network.connect();
    const [owner, coOwner, outsider, associate] = await ethers.getSigners();
    const Bank = await ethers.getContractFactory("RegistryBankMock");
    const bank = await Bank.deploy();
    const Token = await ethers.getContractFactory("RegistryTokenMock");
    const token = await Token.deploy(await bank.getAddress());
    const Registry = await ethers.getContractFactory("DeploymentRegistry");
    const registry = await Registry.deploy(owner.address, coOwner.address);
    return { ethers, owner, coOwner, outsider, associate, bank, token, registry, Token };
  }

  it("records a deployed token, validated bank, version, chain, code hash, and associate addresses", async function () {
    const { ethers, coOwner, associate, bank, token, registry } = await deployFixture();
    await registry.connect(coOwner).recordDeployment(
      await token.getAddress(),
      ethers.ZeroAddress,
      await bank.getAddress(),
      "1.0.0",
      [associate.address],
    );

    const { record, associates } = await registry.getDeployment(1);
    const code = await ethers.provider.getCode(await token.getAddress());
    expect(record.token).to.equal(await token.getAddress());
    expect(record.bank).to.equal(await bank.getAddress());
    expect(record.version).to.equal("1.0.0");
    expect(record.chainId).to.equal((await ethers.provider.getNetwork()).chainId);
    expect(record.codeHash).to.equal(ethers.keccak256(code));
    expect(record.status).to.equal(0);
    expect(associates).to.deep.equal([associate.address]);
  });

  it("marks the predecessor superseded only when the successor is recorded", async function () {
    const { ethers, owner, bank, token, registry, Token } = await deployFixture();
    const bankAddress = await bank.getAddress();
    await registry.connect(owner).recordDeployment(
      await token.getAddress(), ethers.ZeroAddress, bankAddress, "1.0.0", [],
    );

    const successor = await Token.deploy(bankAddress);
    await registry.connect(owner).recordUpgrade(
      1, await successor.getAddress(), ethers.ZeroAddress, bankAddress, "1.1.0", [],
    );

    const { record: previous } = await registry.getDeployment(1);
    const { record: current } = await registry.getDeployment(2);
    expect(previous.status).to.equal(1);
    expect(current.status).to.equal(0);
    expect(current.predecessorId).to.equal(1);
    expect(await registry.activeRecordForToken(await token.getAddress())).to.equal(0);
    expect(await registry.activeRecordForToken(await successor.getAddress())).to.equal(2);
  });

  it("rejects unauthorized writes and banks without the reward receiver interface", async function () {
    const { ethers, outsider, bank, token, registry } = await deployFixture();
    await expect(
      registry.connect(outsider).recordDeployment(
        await token.getAddress(), ethers.ZeroAddress, await bank.getAddress(), "1.0.0", [],
      ),
    ).to.be.revertedWithCustomError(registry, "UnauthorizedManager");

    const NonReceiver = await ethers.getContractFactory("RegistryNonReceiverMock");
    const badBank = await NonReceiver.deploy();
    const Token = await ethers.getContractFactory("RegistryTokenMock");
    const badBankToken = await Token.deploy(await badBank.getAddress());
    await expect(
      registry.recordDeployment(
        await badBankToken.getAddress(), ethers.ZeroAddress, await badBank.getAddress(), "1.0.0", [],
      ),
    ).to.be.revertedWithCustomError(registry, "InvalidBank");
  });
});
