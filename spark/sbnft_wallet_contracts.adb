pragma SPARK_Mode (On);

package body Sbnft_Wallet_Contracts is

   procedure Mint_Soulbound
     (State       : in out Wallet_State;
      Owner       : Owner_Id;
      Bio1_Commit : Commit_Hash;
      Bio2_Commit : Commit_Hash;
      Verdict     : out Verdict_Kind)
   is
   begin
      State.Minted       := True;
      State.Owner        := Owner;
      State.Agent_Frozen := False;
      State.Bio1_Commit  := Bio1_Commit;
      State.Bio2_Commit  := Bio2_Commit;
      State.Nonce        := 0;
      State.Tx_Count     := 0;
      Verdict            := Sic;
   end Mint_Soulbound;

   procedure Attempt_Transfer
     (State     : in out Wallet_State;
      New_Owner : Owner_Id;
      Verdict   : out Verdict_Kind)
   is
      pragma Unreferenced (State, New_Owner);
   begin
      Verdict := Latratus;
   end Attempt_Transfer;

   procedure Authorize_Agent_Action
     (State          : in out Wallet_State;
      Bio1_Proof     : Commit_Hash;
      Bio2_Proof     : Commit_Hash;
      Expected_Nonce : Counter_Type;
      Verdict        : out Verdict_Kind)
   is
   begin
      if not State.Agent_Frozen
        and then Expected_Nonce = State.Nonce
        and then Bio1_Proof = State.Bio1_Commit
        and then Bio2_Proof = State.Bio2_Commit
      then
         State.Nonce    := State.Nonce + 1;
         State.Tx_Count := State.Tx_Count + 1;
         Verdict        := Sic;
      else
         Verdict := Non;
      end if;
   end Authorize_Agent_Action;

   procedure Freeze_Agent
     (State   : in out Wallet_State;
      Frozen  : Boolean;
      Verdict : out Verdict_Kind)
   is
   begin
      State.Agent_Frozen := Frozen;
      if Frozen then
         Verdict := Latratus;
      else
         Verdict := Sic;
      end if;
   end Freeze_Agent;

   procedure Write_Byte
     (A  : in out Zero_Trace_Arena;
      B  : Byte;
      Ok : out Boolean)
   is
   begin
      if A.Cursor < Arena_Bytes then
         A.Cursor := A.Cursor + 1;
         A.Buf (A.Cursor) := B;
         Ok := True;
      else
         Ok := False;
      end if;
   end Write_Byte;

   procedure Wipe (A : in out Zero_Trace_Arena) is
   begin
      for I in A.Buf'Range loop
         A.Buf (I) := 0;
         pragma Loop_Invariant
           (for all J in A.Buf'First .. I => A.Buf (J) = 0);
      end loop;
      A.Cursor := 0;
      A.Sweeps := A.Sweeps + 1;
   end Wipe;

end Sbnft_Wallet_Contracts;
