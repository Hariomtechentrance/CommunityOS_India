import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import {
  AdminAccountDeletionController,
  PublicAccountDeletionController,
} from './account-deletion.controller';
import { AccountDeletionService } from './account-deletion.service';

@Module({
  imports: [AuthModule],
  controllers: [
    PublicAccountDeletionController,
    AdminAccountDeletionController,
  ],
  providers: [AccountDeletionService],
})
export class AccountDeletionModule {}
