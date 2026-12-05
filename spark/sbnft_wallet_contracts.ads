-- ============================================================================
--  ASGARD KYC / Soulbound-NFT AI Agent Wallet — SPARK Formal Contracts
--  Mirrors the Gno.land Onyx Realm (sbnft_wallet.gno) with mathematical proof
--  of overflow freedom, soulbound immutability, 2-of-2 biometric guard, and
--  Zero-Trace RAM buffer wiping.
-- ============================================================================
pragma SPARK_Mode (On);

package Sbnft_Wallet_Contracts is

   Max_Counter  : constant := 1_000_000_000;
   Arena_Bytes  : constant := 1_024;

   subtype Counter_Type is Natural range 0 .. Max_Counter;
   subtype Commit_Hash  is Natural range 1 .. Natural'Last;
   subtype Owner_Id     is Positive;
   subtype Byte         is Natural range 0 .. 255;

   type Verdict_Kind is (Sic, Non, Latratus);

   type Wallet_State is record
      Minted       : Boolean      := False;
      Owner        : Owner_Id     := 1;
      Agent_Frozen : Boolean      := False;
      Bio1_Commit  : Commit_Hash  := 1;
      Bio2_Commit  : Commit_Hash  := 2;
      Nonce        : Counter_Type := 0;
      Tx_Count     : Counter_Type := 0;
   end record;

   --  MintSoulbound: binds non-transferable identity with two distinct
   --  biometric commitments. Proved free of overflow and duplicate minting.
   procedure Mint_Soulbound
     (State       : in out Wallet_State;
      Owner       : Owner_Id;
      Bio1_Commit : Commit_Hash;
      Bio2_Commit : Commit_Hash;
      Verdict     : out Verdict_Kind)
     with
       Pre  => not State.Minted and then Bio1_Commit /= Bio2_Commit,
       Post => State.Minted
               and then State.Owner = Owner
               and then State.Bio1_Commit = Bio1_Commit
               and then State.Bio2_Commit = Bio2_Commit
               and then not State.Agent_Frozen
               and then State.Nonce = 0
               and then State.Tx_Count = 0
               and then Verdict = Sic;

   --  Transfer is strictly forbidden: Owner NEVER changes (Soulbound invariant).
   procedure Attempt_Transfer
     (State     : in out Wallet_State;
      New_Owner : Owner_Id;
      Verdict   : out Verdict_Kind)
     with
       Pre  => State.Minted,
       Post => State.Owner = State.Owner'Old
               and then State.Minted = State.Minted'Old
               and then Verdict = Latratus;

   --  Authorize_Agent_Action: proves 2-of-2 biometric match, non-frozen state,
   --  monotonic nonce, and guaranteed absence of integer overflow.
   procedure Authorize_Agent_Action
     (State          : in out Wallet_State;
      Bio1_Proof     : Commit_Hash;
      Bio2_Proof     : Commit_Hash;
      Expected_Nonce : Counter_Type;
      Verdict        : out Verdict_Kind)
     with
       Pre  => State.Minted
               and then State.Nonce < Max_Counter
               and then State.Tx_Count < Max_Counter,
       Post => State.Owner = State.Owner'Old
               and then (if not State.Agent_Frozen
                           and then Expected_Nonce = State.Nonce'Old
                           and then Bio1_Proof = State.Bio1_Commit
                           and then Bio2_Proof = State.Bio2_Commit
                         then
                           Verdict = Sic
                           and then State.Nonce = State.Nonce'Old + 1
                           and then State.Tx_Count = State.Tx_Count'Old + 1
                         else
                           Verdict = Non
                           and then State.Nonce = State.Nonce'Old
                           and then State.Tx_Count = State.Tx_Count'Old);

   --  Freeze_Agent: instant owner kill-switch.
   procedure Freeze_Agent
     (State   : in out Wallet_State;
      Frozen  : Boolean;
      Verdict : out Verdict_Kind)
     with
       Pre  => State.Minted,
       Post => State.Owner = State.Owner'Old
               and then State.Agent_Frozen = Frozen
               and then (if Frozen then Verdict = Latratus else Verdict = Sic);

   --  Zero-Trace RAM Arena: proves bounded write (no buffer overflow) and
   --  complete zeroing of every byte on wipe.
   type Byte_Array is array (1 .. Arena_Bytes) of Byte;

   type Zero_Trace_Arena is record
      Buf    : Byte_Array := (others => 0);
      Cursor : Natural range 0 .. Arena_Bytes := 0;
      Sweeps : Counter_Type := 0;
   end record;

   procedure Write_Byte
     (A  : in out Zero_Trace_Arena;
      B  : Byte;
      Ok : out Boolean)
     with
       Post => A.Cursor <= Arena_Bytes
               and then (if A.Cursor'Old < Arena_Bytes then
                           Ok and then A.Cursor = A.Cursor'Old + 1
                           and then A.Buf (A.Cursor) = B
                         else
                           not Ok and then A.Cursor = A.Cursor'Old);

   procedure Wipe (A : in out Zero_Trace_Arena)
     with
       Pre  => A.Sweeps < Max_Counter,
       Post => A.Cursor = 0
               and then A.Sweeps = A.Sweeps'Old + 1
               and then (for all I in A.Buf'Range => A.Buf (I) = 0);

end Sbnft_Wallet_Contracts;
