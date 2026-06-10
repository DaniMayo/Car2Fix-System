package util;

import javax.servlet.http.Part;
import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.util.UUID;

public class FileUploadUtil {

    private static final String UPLOAD_DIR = "vehicle_photos";
    private static final long MAX_FILE_SIZE = 1024 * 1024 * 5; // 5MB

    public static String saveFile(Part filePart, String realPath) throws IOException {
        if (filePart == null || filePart.getSize() == 0) {
            return null;
        }

        if (realPath == null || realPath.trim().isEmpty()) {
            throw new IOException("Upload directory is not available on the server.");
        }

        if (filePart.getSize() > MAX_FILE_SIZE) {
            throw new IOException("Image is too large. Maximum size is 5MB.");
        }

        String fileName = filePart.getSubmittedFileName();
        if (fileName == null || fileName.isEmpty()) {
            return null;
        }

        String contentType = filePart.getContentType();
        if (contentType == null || !contentType.startsWith("image/")) {
            throw new IOException("Only image files are allowed.");
        }

        int extensionIndex = fileName.lastIndexOf(".");
        if (extensionIndex < 0) {
            throw new IOException("Image file must have a valid extension.");
        }

        // Generate unique filename
        String fileExtension = fileName.substring(extensionIndex).toLowerCase();
        String uniqueFileName = UUID.randomUUID().toString() + fileExtension;

        // Create upload directory if it doesn't exist
        String uploadPath = realPath + File.separator + UPLOAD_DIR;
        File uploadDir = new File(uploadPath);
        if (!uploadDir.exists()) {
            uploadDir.mkdirs();
        }

        // Save file
        Path filePath = Paths.get(uploadPath, uniqueFileName);
        try (InputStream inputStream = filePart.getInputStream()) {
            Files.copy(inputStream, filePath, StandardCopyOption.REPLACE_EXISTING);
        }

        // Return relative path
        return UPLOAD_DIR + "/" + uniqueFileName;
    }

    public static void deleteFile(String fileName, String realPath) throws IOException {
        if (fileName == null || fileName.isEmpty()) {
            return;
        }

        String filePath = realPath + File.separator + fileName;
        Files.deleteIfExists(Paths.get(filePath));
    }
}
